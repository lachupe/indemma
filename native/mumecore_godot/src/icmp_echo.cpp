// The platform's ICMP echo (icmp_echo.h; FEAT.466).
#include "icmp_echo.h"

#include <chrono>
#include <cstring>
#include <vector>

#if defined(_WIN32)
#include <winsock2.h>
#include <ws2tcpip.h>
#include <windows.h>
#include <iphlpapi.h>
#include <icmpapi.h>
#else
#include <cerrno>
#include <fcntl.h>
#include <netdb.h>
#include <netinet/in.h>
#include <poll.h>
#include <sys/socket.h>
#include <sys/types.h>
#include <unistd.h>
#endif

namespace icmp {

namespace {

using Clock = std::chrono::steady_clock;

double ms_since(Clock::time_point start) {
	return std::chrono::duration<double, std::milli>(Clock::now() - start).count();
}

// The echo's own bytes after the header: a recognisable pattern, 16 bytes (the system ping's are 56; size is not the
// point here).
constexpr char PAYLOAD[16] = {'i', 'n', 'd', 'e', 'm', 'm', 'a', '-', 'l', 'i', 'n', 'k', '-', 'p', 'n', 'g'};

// A resolved address: IPv4 first, IPv6 when the host has only that.
struct Address {
	sockaddr_storage storage{};
	int length = 0;
	bool v6 = false;
};

bool resolve(const std::string &host, Address &out) {
#if defined(_WIN32)
	WSADATA wsa;
	if (WSAStartup(MAKEWORD(2, 2), &wsa) != 0) {
		return false;
	}
#endif
	addrinfo hints{};
	hints.ai_family = AF_UNSPEC;
	hints.ai_socktype = SOCK_DGRAM;
	addrinfo *list = nullptr;
	bool found = false;
	if (getaddrinfo(host.c_str(), nullptr, &hints, &list) == 0) {
		const addrinfo *pick = nullptr;
		for (const addrinfo *at = list; at != nullptr; at = at->ai_next) {
			if (at->ai_family == AF_INET) {
				pick = at;
				break;
			}
			if (at->ai_family == AF_INET6 && pick == nullptr) {
				pick = at;
			}
		}
		if (pick != nullptr && pick->ai_addrlen <= sizeof(out.storage)) {
			std::memcpy(&out.storage, pick->ai_addr, pick->ai_addrlen);
			out.length = static_cast<int>(pick->ai_addrlen);
			out.v6 = pick->ai_family == AF_INET6;
			found = true;
		}
		freeaddrinfo(list);
	}
#if defined(_WIN32)
	WSACleanup();
#endif
	return found;
}

#if !defined(_WIN32)

// The Internet checksum (RFC 1071). Linux's ping sockets fill it for IPv4 themselves; macOS's want it.
uint16_t checksum(const unsigned char *data, size_t size) {
	uint32_t sum = 0;
	for (size_t at = 0; at + 1 < size; at += 2) {
		sum += static_cast<uint32_t>(data[at] << 8 | data[at + 1]);
	}
	if (size % 2 == 1) {
		sum += static_cast<uint32_t>(data[size - 1] << 8);
	}
	while (sum >> 16) {
		sum = (sum & 0xffff) + (sum >> 16);
	}
	return static_cast<uint16_t>(~sum);
}

class SocketEcho final : public Echo {
public:
	SocketEcho(int fd, const Address &to) :
			fd_(fd), to_(to) {}
	~SocketEcho() override { close(fd_); }

	double ping(uint16_t sequence, int timeout_ms, const std::atomic<bool> &stopping) override {
		unsigned char packet[8 + sizeof(PAYLOAD)] = {};
		packet[0] = to_.v6 ? 128 : 8; // echo request
		packet[4] = static_cast<unsigned char>(ID >> 8);
		packet[5] = static_cast<unsigned char>(ID & 0xff);
		packet[6] = static_cast<unsigned char>(sequence >> 8);
		packet[7] = static_cast<unsigned char>(sequence & 0xff);
		std::memcpy(packet + 8, PAYLOAD, sizeof(PAYLOAD));
		if (!to_.v6) { // IPv6's checksum covers a pseudo-header: the kernel fills it.
			const uint16_t sum = checksum(packet, sizeof(packet));
			packet[2] = static_cast<unsigned char>(sum >> 8);
			packet[3] = static_cast<unsigned char>(sum & 0xff);
		}
		const Clock::time_point sent = Clock::now();
		if (sendto(fd_, packet, sizeof(packet), 0, reinterpret_cast<const sockaddr *>(&to_.storage),
					static_cast<socklen_t>(to_.length)) < 0) {
			return -1.0;
		}
		unsigned char reply[1500];
		while (!stopping.load()) {
			const double waited = ms_since(sent);
			if (waited >= timeout_ms) {
				return -1.0;
			}
			pollfd ready{fd_, POLLIN, 0};
			const int slice = static_cast<int>(timeout_ms - waited) < 20 ? static_cast<int>(timeout_ms - waited) + 1 : 20;
			if (poll(&ready, 1, slice) <= 0) {
				continue;
			}
			const ssize_t got = recv(fd_, reply, sizeof(reply), 0);
			if (got <= 0) {
				continue;
			}
			size_t at = 0;
			// macOS gives IPv4's datagram with its IP header; Linux without. An echo reply's first byte is 0, an IPv4
			// header's 0x4N.
			if (!to_.v6 && got >= 20 && (reply[0] >> 4) == 4) {
				at = static_cast<size_t>(reply[0] & 0x0f) * 4;
			}
			if (static_cast<size_t>(got) < at + 8) {
				continue;
			}
			const unsigned char *head = reply + at;
			const uint16_t seq = static_cast<uint16_t>(head[6] << 8 | head[7]);
			if (head[0] != (to_.v6 ? 129 : 0) || seq != sequence) {
				continue; // another kind of message, or a late reply to an echo already counted lost
			}
#if defined(__APPLE__)
			// macOS hands every ICMP datagram socket every echo reply: match the id too (Linux sets and filters it).
			if (static_cast<uint16_t>(head[4] << 8 | head[5]) != ID) {
				continue;
			}
#endif
			return ms_since(sent);
		}
		return -1.0;
	}

private:
	static constexpr uint16_t ID = 0x4d33;
	int fd_;
	Address to_;
};

#else

class WindowsEcho final : public Echo {
public:
	WindowsEcho(HANDLE handle, HANDLE event, const Address &to) :
			handle_(handle), event_(event), to_(to) {}
	~WindowsEcho() override {
		IcmpCloseHandle(handle_);
		CloseHandle(event_);
	}

	// Asynchronous (an event), so the wait is in slices. The reply buffer must live until the request ends, which its
	// own timeout bounds: once sent, the echo is waited for to the end even when stopping (at most timeout_ms).
	double ping(uint16_t /*sequence*/, int timeout_ms, const std::atomic<bool> &stopping) override {
		if (stopping.load()) {
			return -1.0;
		}
		std::vector<unsigned char> buffer(sizeof(ICMPV6_ECHO_REPLY) + sizeof(ICMP_ECHO_REPLY) + sizeof(PAYLOAD) + 8 + 64);
		ResetEvent(event_);
		const Clock::time_point sent = Clock::now();
		DWORD result;
		if (to_.v6) {
			sockaddr_in6 source{};
			source.sin6_family = AF_INET6;
			result = Icmp6SendEcho2(handle_, event_, nullptr, nullptr, &source,
					reinterpret_cast<sockaddr_in6 *>(&to_.storage), const_cast<char *>(PAYLOAD), sizeof(PAYLOAD), nullptr,
					buffer.data(), static_cast<DWORD>(buffer.size()), static_cast<DWORD>(timeout_ms));
		} else {
			const IPAddr to = reinterpret_cast<const sockaddr_in *>(&to_.storage)->sin_addr.s_addr;
			result = IcmpSendEcho2(handle_, event_, nullptr, nullptr, to, const_cast<char *>(PAYLOAD), sizeof(PAYLOAD),
					nullptr, buffer.data(), static_cast<DWORD>(buffer.size()), static_cast<DWORD>(timeout_ms));
		}
		if (result == 0 && GetLastError() != ERROR_IO_PENDING) {
			return -1.0;
		}
		if (result == 0) {
			// Pending: the event says when it ended; a little past the timeout is the system's own lateness.
			while (WaitForSingleObject(event_, 20) == WAIT_TIMEOUT) {
				if (ms_since(sent) > timeout_ms + 1000.0) {
					return -1.0;
				}
			}
		}
		const double took = ms_since(sent);
		if (to_.v6) {
			if (Icmp6ParseReplies(buffer.data(), static_cast<DWORD>(buffer.size())) == 0) {
				return -1.0;
			}
			const auto *reply = reinterpret_cast<const ICMPV6_ECHO_REPLY *>(buffer.data());
			return reply->Status == IP_SUCCESS ? took : -1.0;
		}
		if (IcmpParseReplies(buffer.data(), static_cast<DWORD>(buffer.size())) == 0) {
			return -1.0;
		}
		const auto *reply = reinterpret_cast<const ICMP_ECHO_REPLY *>(buffer.data());
		return reply->Status == IP_SUCCESS ? took : -1.0;
	}

private:
	HANDLE handle_;
	HANDLE event_;
	Address to_;
};

#endif

} // namespace

Opened open(const std::string &host, bool refuse, std::unique_ptr<Echo> &out) {
	Address to;
	if (!resolve(host, to)) {
		return Opened::Unresolved;
	}
#if defined(_WIN32)
	HANDLE handle = refuse ? INVALID_HANDLE_VALUE : (to.v6 ? Icmp6CreateFile() : IcmpCreateFile());
	if (handle == INVALID_HANDLE_VALUE) {
		return Opened::NotAllowed; // ERROR_ACCESS_DENIED where policy forbids it; nothing else to do either way
	}
	HANDLE event = CreateEventW(nullptr, TRUE, FALSE, nullptr);
	if (event == nullptr) {
		IcmpCloseHandle(handle);
		return Opened::NotAllowed;
	}
	out = std::make_unique<WindowsEcho>(handle, event, to);
	return Opened::Ok;
#else
	int fd = socket(to.v6 ? AF_INET6 : AF_INET, SOCK_DGRAM, to.v6 ? IPPROTO_ICMPV6 : IPPROTO_ICMP);
	if (refuse && fd >= 0) {
		close(fd);
		fd = -1;
		errno = EACCES;
	}
	if (fd < 0) {
		// EACCES/EPERM: the user is outside net.ipv4.ping_group_range (Linux) or the system says no; EPROTONOSUPPORT
		// and the like: no ping sockets here. Each means the same to the player: loss n/a.
		return Opened::NotAllowed;
	}
	fcntl(fd, F_SETFL, fcntl(fd, F_GETFL, 0) | O_NONBLOCK);
	out = std::make_unique<SocketEcho>(fd, to);
	return Opened::Ok;
#endif
}

} // namespace icmp
