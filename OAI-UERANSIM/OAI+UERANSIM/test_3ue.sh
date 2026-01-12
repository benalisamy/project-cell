#!/bin/bash

# --- CONFIGURATION ---
BITRATE="20M"       # 20M par UE = 60M total sur l'UPF
DURATION="30"       # Assez long pour voir la bosse sur Grafana
NAMESPACE="oai"
# ---------------------

SERVER_IP=$(kubectl get pod iperf3 -n $NAMESPACE -o jsonpath='{.status.podIP}')
echo "🎯 Cible (Serveur Iperf) : $SERVER_IP"
echo "🚀 Préparation du Stress Test simultané (3 UEs)..."

# Fonction pour récupérer les infos et lancer iperf en arrière-plan
lancer_test() {
    local UE=$1
    local IP_5G=$2
    
    # Trouver le nom du pod dynamiquement
    local POD=$(kubectl get pods -n $NAMESPACE | grep "$UE" | awk '{print $1}')
    
    if [ -z "$POD" ]; then
        echo "❌ Pod non trouvé pour $UE"
        return
    fi

    echo "📡 Lancement $UE ($POD) sur IP $IP_5G..."
    # Lancement en arrière-plan avec '&'
    kubectl exec -n $NAMESPACE $POD -- iperf3 -c $SERVER_IP -B $IP_5G -u -b $BITRATE -t $DURATION --get-server-output > "res_$UE.txt" 2>&1 &
}

# Lancement des 3 tests en même temps
lancer_test "ue1" "12.1.1.100"
lancer_test "ue2" "12.1.1.101"
lancer_test "ue3" "12.1.1.102"

echo "⏳ Trafic en cours... Vérifiez Grafana maintenant !"
echo "📊 Monitoring : Surveillez le CPU du pod oai-upf."

# Attendre que les 3 processus se terminent
wait

echo "✅ Test terminé. Résultats enregistrés dans res_ue1.txt, res_ue2.txt et res_ue3.txt"
# Petit résumé rapide
grep "receiver" res_ue*.txt
