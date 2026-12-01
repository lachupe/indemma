class_name LauncherSignature
extends RefCounted

# The release manifests are signed (FEAT.424 slice 3; the user, 2026-12-01: "Sign it"). tools/release/sign.py signs a
# manifest's bytes with the release's private RSA key (kept outside every repository); the signature is the detached
# file `<manifest>.sig` beside it (`manifest.json.sig`, PKCS#1 v1.5 over SHA-256, as `openssl dgst -sha256 -sign`
# writes it). The launcher trusts a list of public keys compiled into launcher.pck (LauncherReleaseKey, written by
# `sign.py keygen`): the signing key and a spare, so that a key can be retired (sign with the spare, ship a launcher
# whose list drops the old key and adds a new spare). A manifest is good when any trusted key verifies it. The
# launcher verifies the base and the delta manifest before it plans anything; an unsigned manifest or a bad signature
# is refused. Godot's Crypto.verify (mbedTLS) checks it.

const SUFFIX: String = ".sig"


## The public keys the launcher trusts, compiled in (the signing key and a spare); those that do not load are left out.
static func release_keys() -> Array[CryptoKey]:
	var keys: Array[CryptoKey] = []
	for pem: String in LauncherReleaseKey.PEMS:
		var key := CryptoKey.new()
		if key.load_from_string(pem, true) == OK:
			keys.append(key)
	return keys


## True when `signature` is the signature of `body` by any of `keys`.
static func verify(body: PackedByteArray, signature: PackedByteArray, keys: Array[CryptoKey]) -> bool:
	if signature.is_empty():
		return false
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(body)
	var digest: PackedByteArray = context.finish()
	for key: CryptoKey in keys:
		if key != null and Crypto.new().verify(HashingContext.HASH_SHA256, digest, signature, key):
			return true
	return false


## `key`'s signature of `body` (tests sign their own releases with a key made for the test).
static func sign(body: PackedByteArray, key: CryptoKey) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(body)
	return Crypto.new().sign(HashingContext.HASH_SHA256, context.finish(), key)
