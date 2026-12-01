class_name LauncherReleaseKey
extends RefCounted

# The public halves the launcher trusts for the release manifests' signatures (FEAT.424 slice 3, ADR 0207),
# compiled into launcher.pck: a manifest is good when any of them verifies it. Written by
# `tools/release/sign.py keygen`; the private halves are in keep/release-signing/ on the machine that builds
# releases (the signing key and a spare), never in a repository. Rotation: sign with the spare, then ship a
# launcher whose list drops the retired key and adds a new spare.

const PEMS: Array[String] = [
	"""-----BEGIN PUBLIC KEY-----
MIIBojANBgkqhkiG9w0BAQEFAAOCAY8AMIIBigKCAYEAo4cp97lftqASvUSOKHXc
63eRJcnaKXl+X09vIMZ5VU0RBdibkI+rd1KxdU7nT1UWHRJjOCIXw8Q0tm9hIKUi
fAlqqGJM8OUg44ahhgXFIUnK1k8pJmAy/BA9rWSCaVweKzEI/6K1M+0qiYnNdIuN
nyRB3h8O30+C09dF0FVBBUvS0YbJtWXiF+m67nUaUvg53ehgDDBlcD0I8M3yVsOI
pHY6EvBWwgYyUH5L1nxlMOKUV7+t49t35QUT0Io2CpyySLSIEOYquJ3I10YAFPky
/x5IGOd/Dx0tpi7UMrEo1kf4QOzXw2evrcb1yVG619JwdkWA69xCHzAMt4nKgOD6
5/NGFgZLQnD2JEjayt81JyCvoQs5iLZlqgECo4QKjr6zlVSsUe+MlH7Rv7i243w+
sGPpViMIx61xHK72Cfm6uDmkAv8LHShtVQY10Qo1/qPykeTbR0vYwQaIkqsJZ/DG
vnDUKJgW/RUAAvFlzTn6xCnAiiVJsiORwzbiOC6vVBqZAgMBAAE=
-----END PUBLIC KEY-----
""",
	"""-----BEGIN PUBLIC KEY-----
MIIBojANBgkqhkiG9w0BAQEFAAOCAY8AMIIBigKCAYEAptczYjDzA6NuCpXy7HUi
BKkL3M4b/bmst+uCX9JM4ZTeOl8lYxPibFWRa5QRequsijdGgkucxp24zTQJaPCx
l8tSCL2X8v9pOqL7QQUiLmIpSl2DErRWXwZ47en2M8bSOhPYcxK8/S9qTrVp3fld
1f7Ka0XlfoLUq2XsDfjJg9eWjn5+gMFabmXWSox0P/HJTkS4bZT6R6UnSN+LGEyn
T0/K+JG4UorGXBkWm8ck28/EdaTsk+sb+d+jBwiHzja8KQGTlg0d8R617nHt3xPE
RY4zTm7bNWI4TQ0n/lpDhVSZETAGBq93N2tIk4NXLJSspxPf1Vbn6iaDYiuFh0E1
TS0ouXEs7SSELBuz7h0LqP2bTOVerTzbyi38moQHNcox+SoX4AwBU9oTEvnovyjb
5ZzeMffUIagZc5DuUXxcXheqB/pilJdNJ3uj+6CihDGyM5jYXbw6RTxRgBJGqJZm
qoT1Io1wx5Jiz1yhl3hvECSpDRWCkvqExMUn53SrWrQ/AgMBAAE=
-----END PUBLIC KEY-----
""",
]
