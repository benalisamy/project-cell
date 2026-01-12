#!/bin/bash

# --- CONFIGURATION ---
BITRATE="50M"       # Débit limité à 10 Mbps (plus sûr pour la stabilité)
DURATION="10"       # Durée réduite à 15 secondes
PAUSE="15"          # Pause plus longue pour laisser le CPU redescendre
# ---------------------

# 1. On récupère l'IP du serveur iperf
SERVER_IP=$(kubectl get pod iperf3 -n oai -o jsonpath='{.status.podIP}')
echo "🎯 Cible (Serveur Iperf) : $SERVER_IP"
echo "----------------------------------------"

# 2. La liste de tes UEs
UES=("ue1" "ue2" "ue3")

# 3. La boucle corrigée
for UE in "${UES[@]}"; do
    echo "🔍 Recherche du pod pour $UE..."
    
    POD_NAME=$(kubectl get pods -n oai | grep "$UE" | awk '{print $1}')
    
    if [ -z "$POD_NAME" ]; then
        echo "❌ Pod non trouvé pour $UE !"
        continue
    fi

    # Vérification de l'interface uesimtun0
    UE_IP=$(kubectl exec -n oai $POD_NAME -- ip -4 a show uesimtun0 2>/dev/null | grep inet | awk '{print $2}' | cut -d/ -f1)

    if [ -z "$UE_IP" ]; then
        echo "⚠️ $UE : Interface uesimtun0 absente (UE non connecté)."
        continue
    fi

    echo "✅ Pod trouvé : $POD_NAME"
    echo "📡 IP 5G détectée : $UE_IP"
    echo "🚀 Lancement du test UDP limité à $BITRATE..."
    
    # MODIFICATIONS CLÉS :
    # -u : Utilise UDP au lieu de TCP (évite l'engorgement des buffers)
    # -b : Limite le débit pour ne pas saturer le lien simulé
    # --get-server-output : Affiche les résultats vus par le serveur
    kubectl exec -n oai $POD_NAME -- iperf3 -c $SERVER_IP -B $UE_IP -u -b $BITRATE -t $DURATION --get-server-output
    
    echo "----------------------------------------"
    echo "😴 Pause de $PAUSE secondes..."
    sleep $PAUSE
done

echo "🎉 Tous les tests sont terminés proprement !"
