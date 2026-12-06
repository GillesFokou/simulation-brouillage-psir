import numpy as np
import matplotlib.pyplot as plt
from scipy.special import erfc

# Configuration esthétique des graphiques
plt.rcParams.update({'font.size': 11, 'figure.figsize': (8, 5)})
np.random.seed(42)

# =========================================================================
# GRAPHE 1 : Chaîne de référence BPSK sous bruit AWGN (Scénario 0)
# =========================================================================
num_bits_ref = 200000
eb_no_db = np.arange(0, 11, 1)
bits_in = np.random.randint(0, 2, num_bits_ref)
tx_signal = 2 * bits_in - 1  # Modulation BPSK (-1 / +1)

ber_sim = []
for eb_no in eb_no_db:
    eb_no_lin = 10 ** (eb_no / 10)
    noise_std = np.sqrt(1 / (2 * eb_no_lin))
    rx_signal = tx_signal + noise_std * np.random.randn(num_bits_ref)
    bits_out = (rx_signal > 0).astype(int)
    ber_sim.append(np.mean(bits_in != bits_out))

ber_theory = 0.5 * erfc(np.sqrt(10 ** (eb_no_db / 10)))

plt.figure()
plt.semilogy(eb_no_db, ber_sim, 'bo-', linewidth=2, label='Simulation BPSK')
plt.semilogy(eb_no_db, ber_theory, 'r--', linewidth=2, label='Théorie BPSK (AWGN)')
plt.grid(True, which='both', linestyle='--', alpha=0.7)
plt.xlabel('$E_b/N_0$ (dB)')
plt.ylabel("Taux d'erreur binaire (BER)")
plt.title('Scénario 0 : Performance de la chaîne BPSK de référence')
plt.legend()
plt.tight_layout()
plt.savefig('graphe1_reference_awgn.png', dpi=300)
plt.close()

# =========================================================================
# GRAPHE 2 : Impact du brouillage (Tone & Barrage) + Détection RSSI (Scénario 1)
# =========================================================================
num_bits = 100000
eb_no_fixe = 8.0  # Canal propre de base
sjr_db = np.arange(-15, 11, 2)

bits_in = np.random.randint(0, 2, num_bits)
tx_signal = 2 * bits_in - 1
p_signal = np.mean(tx_signal ** 2)

noise_std = np.sqrt(1 / (2 * (10 ** (eb_no_fixe / 10))))
signal_avec_bruit = tx_signal + noise_std * np.random.randn(num_bits)
p_nominale_dbw = 10 * np.log10(np.mean(signal_avec_bruit ** 2))

ber_tone = []
ber_barrage = []
puissance_recue_dbw = []
t = np.arange(num_bits)
f_jam = 0.05

for sjr in sjr_db:
    sjr_lin = 10 ** (sjr / 10)
    p_jam = p_signal / sjr_lin

    # Attaque 1 : Single-Tone Jamming
    tone_jammer = np.sqrt(2 * p_jam) * np.sin(2 * np.pi * f_jam * t)
    rx_tone = signal_avec_bruit + tone_jammer
    ber_tone.append(np.mean(bits_in != (rx_tone > 0)))

    # Attaque 2 : Barrage Jamming
    barrage_jammer = np.sqrt(p_jam) * np.random.randn(num_bits)
    rx_barrage = signal_avec_bruit + barrage_jammer
    ber_barrage.append(np.mean(bits_in != (rx_barrage > 0)))

    # Métrique de détection énergétique (RSSI)
    puissance_recue_dbw.append(10 * np.log10(np.mean(rx_barrage ** 2)))

fig, (ax1, ax2) = plt.subplots(2, 1, figsize=(8, 7), sharex=True)

ax1.semilogy(sjr_db, ber_tone, 's-', color='darkorange', linewidth=2, label='Single-Tone Jamming')
ax1.semilogy(sjr_db, ber_barrage, '^-', color='crimson', linewidth=2, label='Barrage Jamming')
ax1.grid(True, which='both', linestyle='--', alpha=0.7)
ax1.set_ylabel('BER')
ax1.set_title('Scénario 1 : Impact du brouillage sans protection et détection énergétique')
ax1.legend()

ax2.plot(sjr_db, puissance_recue_dbw, 'ko-', linewidth=2, label='Puissance totale reçue')
ax2.axhline(p_nominale_dbw + 3, color='red', linestyle='--', linewidth=1.5, label='Seuil d\'alerte (+3 dB)')
ax2.axvspan(-1, 6, color='yellow', alpha=0.2, label="Zone d'ombre détection")
ax2.grid(True, linestyle='--', alpha=0.7)
ax2.set_xlabel('Rapport Signal sur Brouillage - SJR (dB)')
ax2.set_ylabel('Puissance reçue (dBW)')
ax2.legend()

plt.tight_layout()
plt.savefig('graphe2_impact_detection.png', dpi=300)
plt.close()

# =========================================================================
# GRAPHE 3 : Gain de résilience par étalement de spectre DSSS (Scénario 2)
# =========================================================================
num_bits_dsss = 30000
sf = 16  # Facteur d'étalement (16 chips/bit -> Gain théorique = 12.04 dB)

bits_dsss = np.random.randint(0, 2, num_bits_dsss)
tx_bpsk = 2 * bits_dsss - 1
pn_code = 2 * np.random.randint(0, 2, sf) - 1

# Étalement du signal
tx_dsss = np.kron(tx_bpsk, pn_code)
p_sig_dsss = np.mean(tx_dsss ** 2)

ber_sans_prot = []
ber_avec_dsss = []

for sjr in sjr_db:
    sjr_lin = 10 ** (sjr / 10)
    p_jam = p_sig_dsss / sjr_lin

    # Sans protection
    rx_no_prot = tx_bpsk + noise_std * np.random.randn(num_bits_dsss) + np.sqrt(p_jam) * np.random.randn(num_bits_dsss)
    ber_sans_prot.append(np.mean(bits_dsss != (rx_no_prot > 0)))

    # Avec DSSS (bruit ajusté par chip + brouillage)
    noise_chip_std = noise_std * np.sqrt(sf)
    rx_dsss = tx_dsss + noise_chip_std * np.random.randn(num_bits_dsss * sf) + np.sqrt(p_jam) * np.random.randn(num_bits_dsss * sf)
    
    # Désétalement par corrélation
    rx_matrix = rx_dsss.reshape(num_bits_dsss, sf)
    despread = np.dot(rx_matrix, pn_code) / sf
    ber_avec_dsss.append(np.mean(bits_dsss != (despread > 0)))

plt.figure()
plt.semilogy(sjr_db, ber_sans_prot, 'ro-', linewidth=2, label='Sans protection (BPSK)')
plt.semilogy(sjr_db, ber_avec_dsss, 'gs-', linewidth=2, label=f'Avec protection DSSS (SF = {sf})')
plt.annotate('Gain de traitement ≈ 12 dB', xy=(-4, 0.04), xytext=(-13, 0.005),
             arrowprops=dict(facecolor='black', shrink=0.05, width=1.5, headwidth=7),
             fontsize=10, fontweight='bold')
plt.grid(True, which='both', linestyle='--', alpha=0.7)
plt.xlabel('Rapport Signal sur Brouillage - SJR (dB)')
plt.ylabel("Taux d'erreur binaire (BER)")
plt.title('Scénario 2 : Gain de résilience apporté par le DSSS face au Barrage Jamming')
plt.legend()
plt.tight_layout()
plt.savefig('graphe3_protection_dsss.png', dpi=300)
plt.close()