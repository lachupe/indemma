// One ICMP echo at a time to one host, with no third-party library (FEAT.466): the platform's own way, no privileges.
//
//   Linux, macOS: an ICMP datagram socket, socket(AF_INET, SOCK_DGRAM, IPPROTO_ICMP) ("ping sockets"; Linux allows it to
//                 the groups in net.ipv4.ping_group_range, the default on systemd distributions). Linux sets the echo's
//                 id itself and filters replies by it, so a reply is matched on its sequence; macOS on both.
//   Windows:      IcmpCreateFile/Icmp6CreateFile and IcmpSendEcho2/Icmp6SendEcho2 (iphlpapi), with an event, waited on
//                 in short slices.
//
// No Godot types here: icmp_probe.cpp (IcmpProbe) runs it on its own thread. Not thread-safe itself: one thread uses it.
#pragma once

#include <atomic>
#include <cstdint>
#include <memory>
#include <string>

namespace icmp {

// How opening went.
enum class Opened {
	Ok,
	// The system refuses ICMP to this user (EACCES/EPERM, or no such socket kind): loss is n/a here.
	NotAllowed,
	// The host has no address.
	Unresolved,
};

class Echo {
public:
	virtual ~Echo() = default;
	// One echo with this sequence number; waits up to timeout_ms for its reply, in slices, and gives up early when
	// `stopping` turns true. The round trip in milliseconds, or a negative number for none (lost, or stopped).
	virtual double ping(uint16_t sequence, int timeout_ms, const std::atomic<bool> &stopping) = 0;
};

// Resolves `host` (IPv4 first, IPv6 when it has only that) and opens the echo. `refuse` acts as if the system refused
// the socket with EACCES, through the same path (IcmpProbe's test hook). `out` is set when Ok.
Opened open(const std::string &host, bool refuse, std::unique_ptr<Echo> &out);

} // namespace icmp
