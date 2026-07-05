# Part 4 — Cloud Computing Models and Network Infrastructure

## Task 4.1 — OSI Model and Protocol Mapping

**a. A student's browser sends an HTTP request to the SARS server.**
- **Layer:** Application layer (Layer 7)
- **Protocol/technology:** HTTP
- HTTP is an application-layer protocol that defines the format of the request/response content that the browser and server directly exchange, independent of how that data is physically transported.

**b. The SARS server's NIC detects a corrupted frame during reception and discards it.**
- **Layer:** Data Link layer (Layer 2)
- **Protocol/technology:** Ethernet — Frame Check Sequence (FCS/CRC)
- Ethernet appends a CRC-based Frame Check Sequence to every frame, and the receiving NIC recalculates and compares this checksum to detect bit errors introduced during transmission, discarding any frame that fails the check.

**c. The TCP three-way handshake is completed between the student's browser and the SARS server before any application data is sent.**
- **Layer:** Transport layer (Layer 4)
- **Protocol/technology:** TCP
- TCP establishes a reliable, connection-oriented session via the SYN → SYN-ACK → ACK exchange, so both ends agree on initial sequence numbers before any application data flows.

**d. The university's router looks up the destination IP address and forwards a packet toward the SARS server.**
- **Layer:** Network layer (Layer 3)
- **Protocol/technology:** IP (routing table lookup)
- The network layer uses the destination IP address and the router's routing table to determine the correct next hop and forward the packet across networks toward its ultimate destination.

---

## Task 4.2 — TCP vs UDP Selection

**a. Transmitting student marks records from the application server to the database server:**

This should use **TCP**. Marks data must arrive completely and correctly — a silently lost or corrupted marks update could produce an incorrect academic record with no way to detect the loss. TCP's guarantee of reliable, ordered delivery through acknowledgments and automatic retransmission ensures every marks record is confirmed to have arrived intact, which is exactly the guarantee this data needs and which UDP does not provide.

**b. Streaming live video of a guest lecture to remote students:**

This should use **UDP**. Live video streaming needs low latency far more than it needs perfect completeness — a dropped frame that is simply skipped causes a brief, tolerable visual glitch, whereas waiting for TCP's retransmission of that same dropped frame would introduce a lag/stall that is worse for a live broadcast than the glitch itself. The specific property that makes TCP unsuitable here is its retransmission guarantee: TCP's insistence on redelivering every lost packet in order directly conflicts with live streaming's requirement to keep moving forward in real time rather than pause to recover old data.

---

## Task 4.3 — Cloud Deployment and Service Model Selection

### Use Case A — Financial payroll system (sensitive salary data, strict data-residency regulations)

**a. Deployment model: Private cloud.** Because payroll data is highly sensitive and subject to strict data-residency regulations, a private cloud gives the university exclusive control over exactly where the underlying infrastructure is physically located and who can access it — a guarantee that shared public infrastructure cannot provide.

**b. Service model: IaaS.** IaaS gives the university direct control over the virtual machines' operating system, storage location, and security configuration, which is necessary to enforce the specific compliance and data-residency requirements a payroll system is legally required to meet.

### Use Case B — Research team, temporary high-performance computing, six-week project, wants to avoid buying hardware

**a. Deployment model: Public cloud.** Since the need is explicitly temporary (six weeks) and the stated goal is to avoid purchasing hardware, the pay-as-you-go, shared-infrastructure nature of public cloud lets the team rent large-scale compute only for the exact duration needed, with no long-term ownership commitment.

**b. Service model: IaaS.** The research team needs raw computing power they can configure to run their own custom simulation software, so IaaS — which provides bare virtual machines/compute instances the team fully controls — gives them that flexibility, unlike PaaS or SaaS, which would restrict them to a specific platform or a finished application.

### Use Case C — Shared email and document collaboration platform, no local installation, fully managed by the provider

**a. Deployment model: Public cloud.** Since this is a general-purpose collaboration tool with no special data-isolation requirement, public cloud's broadly accessible, cost-efficient shared infrastructure — fully operated by the provider — is the natural fit.

**b. Service model: SaaS.** The requirement is explicitly a ready-to-use platform with no local software installation, fully managed and updated by the provider — which is precisely what SaaS delivers: a complete, provider-maintained application accessed directly by end users, with zero infrastructure or platform management on the university's side.

### c. Three risks — cloud computing challenge and mitigation

**Risk 1: "Student data stored on third-party infrastructure could be accessed without authorization."**
- **Challenge:** Data security / loss of control (multi-tenancy risk).
- **Mitigation:** Encrypt student data both at rest and in transit, and enforce strict identity and access management (IAM) policies so only authorized SARS components and personnel can decrypt or read it — ideally using customer-managed encryption keys so even the provider's own staff cannot access the plaintext data.

**Risk 2: "If the cloud provider experiences an outage, SARS becomes unreachable during examination results."**
- **Challenge:** Availability / reliability risk (dependency on the provider's uptime).
- **Mitigation:** Deploy SARS across multiple availability zones (or regions) with automatic failover, so a localized outage doesn't take the whole application down; for the highest-criticality windows (like result publication), consider a multi-region or multi-cloud redundancy strategy.

**Risk 3: "The university has customized SARS so heavily for the current provider's APIs that migrating would require rewriting the entire application."**
- **Challenge:** Vendor lock-in.
- **Mitigation:** Build SARS using open standards and portable, containerized services (e.g. Docker/Kubernetes) behind cloud-agnostic abstractions, rather than calling the provider's proprietary APIs directly wherever an open alternative exists — so components can be redeployed to a different provider without a full rewrite.

### d. Encryption at rest: provider-managed vs. customer-managed

**Provider-managed encryption:**
- **Security advantage:** Key rotation and the underlying key-management infrastructure are handled by the provider's dedicated security specialists, reducing the risk of the university itself mishandling or losing keys.
- **Operational disadvantage:** The university has no visibility into, or independent audit trail of, exactly who at the provider can access the keys — it must fully trust the provider's internal controls with no way to verify them directly.

**Customer-managed encryption:**
- **Security advantage:** The university retains exclusive custody of the raw key material in its own KMS; the provider's storage layer only ever requests decryption permission and never holds the actual key, meaning even a compromised or legally compelled provider cannot decrypt the data without the university's authorization.
- **Operational disadvantage:** The university now bears full responsibility for securely managing, rotating, and backing up its own keys — losing access to the KMS or its keys could make the encrypted data permanently unrecoverable, and operating the KMS itself is additional infrastructure to maintain.

**Recommendation:** **Customer-managed encryption** for SARS student academic records. Academic records are protected personal data for which the university, not the cloud vendor, is legally accountable; keeping key custody with the university (rather than the provider) is what lets the university actually prove and enforce that no party — including the cloud provider — can access student data without its explicit authorization.

---

## Task 4.4 — 5G Security Evolution

### a. Two 2G vulnerabilities and the 3G improvement that addressed each

**Vulnerability 1: Weak radio-link encryption.** 2G (GSM) relied on weak encryption algorithms (A5/1, A5/2) that are now practically breakable, allowing an attacker to eavesdrop on calls and data over the air. **3G improvement:** introduced substantially stronger encryption (UMTS/KASUMI-based ciphers with longer keys), making passive interception of the radio link far harder.

**Vulnerability 2: No network authentication.** 2G only required the *phone* to authenticate itself to the network — the network never had to prove its own identity to the phone — which allowed a fake base station ("IMSI catcher") to impersonate a legitimate cell tower and trick devices into connecting to it. **3G improvement:** introduced mutual authentication via the UMTS AKA protocol, so the device and the network both authenticate each other, preventing a rogue base station from successfully impersonating the real network.

### b. Subscription Concealed Identifier (SUCI)

**Security problem solved:** In earlier generations, the permanent subscriber identity (IMSI) was transmitted in plaintext during initial network attach, so anyone passively monitoring the radio link could capture it and use it to identify or track a specific subscriber. SUCI solves this by encrypting the permanent identifier before it is ever transmitted over the air, so an eavesdropper can no longer read the subscriber's true identity directly from that message.

**Attack it prevents:** This most directly prevents an **IMSI catcher** attack — an IMSI catcher's core capability depends on being able to capture a device's plaintext permanent identity to track, locate, or impersonate that specific subscriber; once the identifier is concealed, that capability is defeated.

### c. Four architectural pillars of 5G

1. **Enhanced Mobile Broadband (eMBB)** — delivers very high data rates and network capacity for bandwidth-intensive applications such as high-definition video streaming.
2. **Ultra-Reliable Low-Latency Communications (URLLC)** — provides extremely low latency and very high reliability for time-critical applications, such as autonomous systems or remote-controlled equipment.
3. **Massive Machine-Type Communications (mMTC)** — supports a very high density of connected, low-power devices per cell, enabling large-scale IoT deployments.
4. **Network Slicing** — partitions the same physical network infrastructure into multiple isolated virtual networks, each configured with the specific performance and security characteristics its use case requires.

---

## Task 4.5 — Network Operating System Choice

**a. Recommendation: Client-server NOS.**

For a network of 2,000 devices across 15 buildings requiring centralized authentication, file sharing, and role-based access policies, a client-server NOS is the right choice for two specific reasons: (1) it stores authentication credentials and access policies in one central directory service, so every one of the 2,000 devices can be managed and audited from a single point, rather than each device holding its own local copy of accounts and permissions; and (2) it is built to scale to large device counts and multiple physical locations through centralized administration, whereas a peer-to-peer NOS requires configuring sharing and access settings machine-by-machine, which becomes unmanageable at this scale.

**b. Security feature client-server NOS provides that peer-to-peer cannot, at this scale:**

**Centralized, role-based access control** managed from a single authentication server (e.g. a directory service), which enforces consistent security policy across every device from one location. This matters at 2,000 devices because manually configuring, auditing, and revoking permissions on each individual machine in a peer-to-peer model would be operationally infeasible and highly error-prone — a single missed or misconfigured machine becomes a security gap. Centralized management lets administrators grant, audit, and immediately revoke access uniformly, which a peer-to-peer NOS has no mechanism to do at this scale.
