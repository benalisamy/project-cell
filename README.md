5G Standalone Core Deployment: OAI + UERANSIM
This repository provides a comprehensive walkthrough for building a Kubernetes (K8s) cluster and deploying the OpenAirInterface (OAI) 5G Standalone (SA) Core, integrated with UERANSIM and monitoring tools (Prometheus/Grafana).

📊 System Overview
The platform utilizes OAI 5G Core v2.1.0, implementing 3GPP Release 16 in a cloud-native environment. The architecture consists of 10 primary pods:

MySQL, UDR, and UDM: Store and manage user data, subscription information, and policy configurations.

NRF (Network Repository Function): Maintains a registry of network functions and supports service discovery.

AUSF (Authentication Server Function): Enables the AMF to authenticate the User Equipment (UE).

AMF (Access and Mobility Management Function): Main signaling point for UE connections and mobility.

SMF (Session Management Function): Manages PDU sessions, IP allocation, and session control.

UPF (User Plane Function): Routes user traffic between the RAN and external data networks.

🛠️ Tools Setup: Helm, Multus, and Namespace
Before deploying the core, configure the following tools on a Linux Ubuntu 64-bit K8s cluster:

Helm and Helm Spray
Install Helm CLI and the helm-spray plugin to manage complex application lifecycles:

Bash

helm plugin install https://github.com/ThalesGroup/helm-spray
Multus CNI
Mandatory for attaching multiple network interfaces to pods (required for 5G traffic separation):

Clone: git clone https://github.com/k8snetworkplumbingwg/multus-cni.git.

Apply: kubectl apply -f multus-cni/deployments/multus-daemonset-thick.yml.

Namespace and Repository
Bash

kubectl create ns oai
git clone https://github.com/benalisamy/project-cell.git
🚀 OAI 5G SA Core Deployment
Navigate to the OAI-UERANSIM/OAI+UERANSIM folder and run:

Bash

helm dependency update oai-5g-core/oai-5g-basic
helm install 5gc oai-5g-core/oai-5g-basic/ -n oai
Verify status: kubectl get pods -n oai.

📡 UERANSIM Deployment
UERANSIM emulates both the 5G UE and the gNodeB (gNB).

Deploying the gNB
Bash

helm install ueransim-gnb ueransim-5g-ran/ueransim-gnb/ -n oai
Deploying the UE
Launch a single UE or a batch:

Bash

# For a single UE
helm install ueransim-ue1 ueransim-5g-ran/ueransim-ue1/ -n oai

# For multiple UEs (e.g., 10 UEs)
helm install ueransim-gnb ueransim-5g-ran/ueransim-gnb/ -n oai --set ues.enabled=true --set ues.count=10
📈 Monitoring Setup
Observability is provided via Prometheus and Grafana in a dedicated namespace.

Namespace: kubectl create namespace monitoring.

Prometheus Setup:

RBAC: kubectl create -f prometheus/clusterRole.yaml.

Config: kubectl create -f prometheus/config-map.yaml.

Deploy: kubectl create -f prometheus/prometheus-deployment.yaml.

Service: kubectl create -f prometheus/prometheus-service.yaml -n monitoring.

Kube State Metrics: kubectl apply -f kube-state-metrics-configs/.

Grafana Setup:

Deploy: Apply grafana-datasource-config.yaml, deployment.yaml, and service.yaml.

Access: kubectl port-forward -n monitoring <grafana-pod-name> 3000 &.

Dashboard: Import Kubernetes Pods monitoring via Prometheus.json.

⚡ Traffic Generation using iPerf3
Use iPerf3 to measure network throughput across the 5G User Plane.

Server: kubectl run iperf3 --image=maitaba/iperf3:latest.

Client Testing: Execute the automated script to initiate UE connections:

Bash

chmod +x test_iperf3.sh
./test_iperf3.sh
