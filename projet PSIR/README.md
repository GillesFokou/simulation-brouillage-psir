\# Simulation de brouillage et protection DSSS



Simulation en Python (`numpy`, `matplotlib`, `scipy`) couvrant :

\- \*\*Scénario 0\*\* : chaîne BPSK de référence sous bruit AWGN

\- \*\*Scénario 1\*\* : impact du brouillage (\*Single-Tone\* et \*Barrage\*) et détection énergétique (RSSI)

\- \*\*Scénario 2\*\* : gain de résilience par étalement de spectre à séquence directe (DSSS)



\## Exécution avec Docker



docker build -t sim-brouillage .

docker run --rm -v "%cd%:/app" sim-brouillage

