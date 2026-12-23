# Site-B (branch) - VPN parts only, RouterOS 7.25.3
# Cleaned for publishing: lab addresses only, no keys. Not a full router export.
# Replace <SHARED-KEY> with your own long random key, the same on both routers.

/interface bridge
add name=office-lan comment="Simulated office LAN"
add name=Finance-B comment="Finance LAN"
/ip address
add address=192.168.99.20/24 interface=ether3 comment="Link to Site-A"
add address=10.60.60.1/24 interface=office-lan
add address=10.61.61.1/24 interface=Finance-B

/ip ipsec profile
add name=S2S-P1 dh-group=modp2048 enc-algorithm=aes-256 hash-algorithm=sha256
/ip ipsec proposal
add name=S2S-P2 auth-algorithms=sha256 enc-algorithms=aes-256-cbc \
    pfs-group=modp2048
/ip ipsec peer
add name=to-Site-A address=192.168.99.2/32 local-address=192.168.99.20 \
    exchange-mode=ike2 profile=S2S-P1
/ip ipsec identity
add peer=to-Site-A auth-method=pre-shared-key secret="<SHARED-KEY>"
/ip ipsec policy
add peer=to-Site-A tunnel=yes level=unique proposal=S2S-P2 \
    src-address=10.60.60.0/24 dst-address=10.50.50.0/24
add peer=to-Site-A tunnel=yes level=unique proposal=S2S-P2 \
    src-address=10.61.61.0/24 dst-address=10.51.51.0/24 \
    comment="Finance branch - Finance HQ"

# These must sit above any masquerade rule
/ip firewall nat
add chain=srcnat action=accept src-address=10.61.61.0/24 \
    dst-address=10.51.51.0/24 comment="No NAT for finance tunnel"
add chain=srcnat action=accept src-address=10.60.60.0/24 \
    dst-address=10.50.50.0/24 comment="No NAT for tunnel"

/ip firewall filter
add chain=input action=accept protocol=udp dst-port=500,4500 \
    src-address=192.168.99.2 comment="IPsec IKE from Site-A"
add chain=input action=accept protocol=ipsec-esp \
    src-address=192.168.99.2 comment="IPsec ESP from Site-A"
add chain=input action=accept ipsec-policy=in,ipsec \
    comment="Traffic arriving via tunnel"

/ip route
add dst-address=10.50.50.0/24 gateway=192.168.99.2 \
    comment="Site-A LAN via IPsec"
