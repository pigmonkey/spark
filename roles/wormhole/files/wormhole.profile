# Firejail profile for magic-wormhole
include wormhole.local

include default.profile
include disable-devel.inc

private-dev
private-etc @tls-ca
