# 5G SA on Kubernetes (OAI + UERANSIM) with Monitoring (Prometheus/Grafana)

This repository contains a lab-scale deployment of a **5G Standalone (SA)** setup running on **Kubernetes**, based on **OpenAirInterface (OAI) 5G Core v2.1.0**, a simulated **NG-RAN + UE** using **UERANSIM**, and an observability stack using **Prometheus + Grafana**.

The project was built as part of the **Sorbonne University – Master 2 Networks (CELL: Cellular Networks)** course (Academic Year **2025–2026**).

---

## Architecture (High Level)

**Namespace:** `oai`  
**Core:** OAI 5GC (AMF, SMF, UPF, NRF, AUSF, UDM, UDR, MySQL, …)  
**RAN/UE:** UERANSIM (gNB + one or more UEs)  
**Monitoring:** Prometheus + kube-state-metrics + Grafana (namespace `monitoring`)  
**Networking:** Multus CNI for multi-interface pods (macvlan) when required (notably UPF/data paths).

> You can find the full report in the `/report` folder (if included) and the project diagrams in `/docs` (if included).

---

## Repository Layout (Suggested)

Depending on your current repository, you can align with something like:

```text
.
├── OAI-UERANSIM/
│   ├── oai-5g-core/                 # OAI core helm charts
│   └── ueransim-5g-ran/             # UERANSIM helm charts (gnb + ues)
├── multus/                          # Multus install + NetworkAttachmentDefinitions (optional)
├── monitoring/
│   ├── prometheus/
│   ├── grafana/
│   └── kube-state-metrics-configs/
├── scripts/
│   └── test_iperf3.sh               # Automated sequential iperf3 tests
├── docs/
│   ├── architecture.png
│   └── dashboards/                  # Grafana JSON dashboards
└── README.md
```

If your tree differs, update this section to match the real structure.

---

## Prerequisites

- **Ubuntu 64-bit** host (or equivalent Linux)
- A working **Kubernetes cluster**
- `kubectl` configured (access to your cluster)
- **Helm v3**
- Optional but recommended:
  - **Multus CNI** (for multiple interfaces / macvlan)
  - Container runtime: `containerd` or Docker (depending on your cluster)

> This is a lab setup. For production-grade deployments, you would typically add hardened networking, SR-IOV/DPDK, persistent storage strategy, and security controls.

---

## Quick Start

### 1) Create the OAI namespace

```bash
kubectl create ns oai
```

### 2) Install Multus (optional but recommended)

If your UPF setup requires multiple network interfaces (N3/N4/N6 separation), install Multus:

```bash
git clone https://github.com/k8snetworkplumbingwg/multus-cni.git
kubectl apply -f multus-cni/deployments/multus-daemonset-thick.yml
```

Then apply your `NetworkAttachmentDefinition` manifests (if provided in this repo), for example:

```bash
kubectl apply -f multus/ -n oai
```

### 3) Deploy OAI 5G Core (Helm)

```bash
cd OAI-UERANSIM/OAI+UERANSIM

helm dependency update oai-5g-core/oai-5g-basic
helm install 5gc oai-5g-core/oai-5g-basic/ -n oai

kubectl get pods -n oai -o wide
```

Wait until core pods are `Running` (some DB-related pods may take a little longer on first boot).

### 4) Deploy UERANSIM (gNB + UE)

Deploy the gNB:

```bash
helm install ueransim-gnb ueransim-5g-ran/ueransim-gnb/ -n oai
```

Deploy a single UE:

```bash
helm install ueransim-ue1 ueransim-5g-ran/ueransim-ue1/ -n oai
```

Or deploy multiple UEs (example: 10):

```bash
helm install ueransim-gnb ueransim-5g-ran/ueransim-gnb/ -n oai   --set ues.enabled=true --set ues.count=10
```

> Note: depending on your chart values, AMF reachability and NGAP/SCTP routing must be correct for successful attach.

---

## Validation Checklist

### Core pods status

```bash
kubectl get pods -n oai
kubectl get svc -n oai
```

### gNB connects to AMF (NG Setup)

Check AMF logs:

```bash
kubectl logs -n oai deploy/<amf-deployment-name> -f
```

You should see NG setup related messages (e.g., NG SETUP REQUEST/RESPONSE).

### UE registers and establishes a PDU session

Check UE logs:

```bash
kubectl logs -n oai deploy/<ue-deployment-name> -f
```

You should see registration success and PDU session establishment (tunnel interface like `uesimtun0` inside the UE pod/container).

### Data-plane test (ping)

Exec inside the UE pod and ping an external host:

```bash
kubectl exec -n oai -it <ue-pod-name> -- ping -c 5 google.com
```

---

## Monitoring (Prometheus + Grafana)

### 1) Create monitoring namespace

```bash
kubectl create namespace monitoring
```

### 2) Deploy Prometheus

```bash
kubectl create -f monitoring/prometheus/clusterRole.yaml
kubectl create -f monitoring/prometheus/config-map.yaml
kubectl create -f monitoring/prometheus/prometheus-deployment.yaml
kubectl create -f monitoring/prometheus/prometheus-service.yaml -n monitoring
```

### 3) Deploy kube-state-metrics

```bash
kubectl apply -f monitoring/kube-state-metrics-configs/
```

### 4) Deploy Grafana

```bash
kubectl create -f monitoring/grafana/grafana-datasource-config.yaml
kubectl create -f monitoring/grafana/deployment.yaml
kubectl create -f monitoring/grafana/service.yaml
```

### 5) Access Grafana

```bash
kubectl get pods -n monitoring
kubectl port-forward -n monitoring <grafana-pod-name> 3000 &
```

Open: `http://localhost:3000`

Import the dashboard JSON (if present), e.g. from:

- `docs/dashboards/Kubernetes Pods monitoring via Prometheus.json`

---

## Traffic Generation (iPerf3)

### Deploy iPerf3 server

```bash
kubectl run iperf3 --image=maitaba/iperf3:latest
```

### Run automated UE tests

```bash
chmod +x scripts/test_iperf3.sh
./scripts/test_iperf3.sh
```

The script is designed to run **sequential tests** (UE1 → UE2 → UE3), typically at **50 Mbps UDP** for **10 seconds**, with a **cool-down** period between runs.

---

## Troubleshooting

### Pods are Running but UE cannot attach

- Verify AMF service IP/port referenced in UERANSIM config (NGAP/SCTP)
- Check that SCTP is allowed/routed correctly in your cluster/network
- Confirm NRF/DB pods are healthy (AMF/SMF dependencies)

### UPF connectivity issues (no internet from UE)

- Confirm N3/N6 interfaces and routes (Multus/macvlan if used)
- Verify external NAT/forwarding on the node if required
- Check UPF logs and SMF PFCP session establishment

### Monitoring shows no metrics

- Confirm Prometheus can reach targets (ServiceMonitor / scrape configs)
- Check Prometheus targets page (port-forward Prometheus if needed)

---

## Results (Example)

In our lab measurements:

- **RTT** from UE to external host was around **~4 ms average**
- Sequential **iperf3** runs achieved **50 Mbps** per UE with stable behavior
- CPU usage spikes correlated with traffic generation, visible in Grafana

> Your exact results depend on node resources, cluster networking, and host load.

---

## Authors

- BENALI Samy
- MEGHAR Malia
- SOUICI Anes

---

## References

- 3GPP 5G Core / SBA concepts (Release 15+)
- OpenAirInterface (OAI) 5G Core
- UERANSIM
- Kubernetes, Helm, Multus CNI
- Prometheus / Grafana

---
