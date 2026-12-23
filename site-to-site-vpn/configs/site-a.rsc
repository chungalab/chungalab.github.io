# Site-A (head office) - VPN parts only, RouterOS 7.25.3
# Cleaned for publishing: lab addresses only, no keys. Not a full router export.
# Replace <SHARED-KEY> with your own long random key, the same on both routers.

/interface bridge
add name=office-lan comment="Simulated office LAN"
add name=Finance-A comment="Finance LAN"
/ip address
add address=192.168.99.2/24 interface=ether3 comment="Link to Site-B"
add address=10.50.50.1/24 interface=office-lan
add address=10.51.51.1/24 interface=Finance-A

/ip ipsec profile
add name=S2S-P1 dh-group=modp2048 enc-algorithm=aes-256 hash-algorithm=sha256
/ip ipsec proposal
add name=S2S-P2 auth-algorithms=sha256 enc-algorithms=aes-256-cbc \
    pfs-group=modp2048
/ip ipsec peer
add name=to-Site-B address=192.168.99.20/32 local-address=192.168.99.2 \
    exchange-mode=ike2 profile=S2S-P1
/ip ipsec identity
add peer=to-Site-B auth-method=pre-shared-key secret="<SHARED-KEY>"
/ip ipsec policy
add peer=to-Site-B tunnel=yes level=unique proposal=S2S-P2 \
    src-address=10.50.50.0/24 dst-address=10.60.60.0/24
add peer=to-Site-B tunnel=yes level=unique proposal=S2S-P2 \
    src-address=10.51.51.0/24 dst-address=10.61.61.0/24 \
    comment="Finance HQ - Finance branch"

# These must sit above any masquerade rule
/ip firewall nat
add chain=srcnat action=accept src-address=10.51.51.0/24 \
    dst-address=10.61.61.0/24 comment="No NAT for finance tunnel"
add chain=srcnat action=accept src-address=10.50.50.0/24 \
    dst-address=10.60.60.0/24 comment="No NAT for tunnel"

/ip firewall filter
add chain=input action=accept protocol=udp dst-port=500,4500 \
    src-address=192.168.99.20 comment="IPsec IKE from Site-B"
add chain=input action=accept protocol=ipsec-esp \
    src-address=192.168.99.20 comment="IPsec ESP from Site-B"
add chain=input action=accept ipsec-policy=in,ipsec \
    comment="Traffic arriving via tunnel"
# Finance guard: must sit above the rule that accepts established traffic
add chain=forward action=drop dst-address=10.61.61.0/24 \
    ipsec-policy=out,none comment="Finance - no unencrypted forward"
add chain=forward action=accept connection-state=established \
    comment="Allow replies"
add chain=output action=drop dst-address=10.61.61.0/24 \
    ipsec-policy=out,none comment="Finance - no unencrypted output"
