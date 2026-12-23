# Site-to-site IPsec VPN with a separate finance tunnel

Two simulated offices, two MikroTik routers, and one question: **if the VPN fails, does finance data leak out unencrypted?**

I built the link, broke it on purpose in two ways, and tested the answer. In both tests, the traffic was stopped at the router.

> This is a virtual lab. No real company network, key or data is used here.

## The problem

Head office and a branch both have finance teams that share private data. That data crosses a network the company doesn't control. It must be encrypted on the way, and it must never fall back to travelling in the clear.

## The design

```mermaid
flowchart LR
  subgraph A[Site-A: head office]
    A1[Office LAN<br/>10.50.50.0/24]
    A2[Finance<br/>10.51.51.0/24]
    RA[Router A<br/>192.168.99.2]
    A1 --- RA
    A2 --- RA
  end
  subgraph B[Site-B: branch]
    RB[Router B<br/>192.168.99.20]
    B1[Office LAN<br/>10.60.60.0/24]
    B2[Finance<br/>10.61.61.0/24]
    RB --- B1
    RB --- B2
  end
  RA == "IPsec: office policy" ==> RB
  RA == "IPsec: finance policy" ==> RB
```

| Part | Choice |
| --- | --- |
| Routers | 2 x MikroTik CHR, RouterOS 7.25.3, on Hyper-V |
| Key exchange | IKEv2 with a pre-shared key |
| Encryption | AES-256, SHA-256, DH group modp2048 (with PFS) |
| Tunnels | One IPsec policy for each pair of networks, `level=unique` |
| Safety net | Firewall rules that drop finance traffic if it isn't encrypted |

## Configuration

The VPN parts of each router, with keys removed:

- [Site-A (head office)](configs/site-a.rsc)
- [Site-B (branch)](configs/site-b.rsc)

They show the design and are not full router backups. Read them before using any part on a real router.

## Tests

| Test from head office | Result |
| --- | --- |
| Finance to branch finance | 4/4 replies |
| Office LAN to branch finance | 0/4, `packet rejected` |
| Office LAN to branch office LAN | 4/4 replies |
| VPN peer switched off | Finance traffic stopped by IPsec itself |
| Finance policy switched off | Finance traffic stopped by the firewall guard |

## What went wrong, and what it taught me

| Mistake | What showed it | Lesson |
| --- | --- | --- |
| Left `/24` off the policy | Tunnel said "active", but pings timed out | "Active" is not proof. Only a test is. |
| Deleted the wrong bridge | The LAN address went invalid | An IP address with no interface does nothing |
| Typed a command on the wrong router | `could not make...` | Read the prompt first |

I also saw IPsec policies stay invalid on RouterOS 7.25.1 after the peer was switched off and on. Rebooting the router cleared it.

## Known limits

- The guard has only been tested with traffic from the router itself. The lab has no PC behind Site-A yet.
- The guard is on Site-A only. A real deployment needs one at each site.
- Nothing here separates the office LAN from finance inside the same site.
- A real deployment should use certificates or a long random key.

## About

Built by Fidel Castro Anyango, network engineer, Nairobi. I'm self-taught, and I used Claude as a tutor. I did the configuring, breaking and fixing myself.

Corrections from other engineers are welcome: please open an issue.
