% =========================================================================
% ÉTAPE 2 : Simulation d'attaques par brouillage (Tone & Barrage Jamming)
% =========================================================================
clear; clc; close all;

%% 1. Paramètres généraux
numBits = 1e5;
EbNo_dB = 8;                   % Niveau de bruit gaussien fixe (canal propre)
SJR_dB = -15:2:10;             % Rapport Signal/Brouillage (SJR) en dB

%% 2. Génération du signal utile (BPSK)
bitsIn = randi([0 1], numBits, 1);
txSignal = 2*bitsIn - 1;       % Mapping : 0 -> -1, 1 -> +1 (puissance moyenne = 1)

EbNo_lin = 10^(EbNo_dB/10);
noiseSigma = sqrt(1 / (2 * EbNo_lin));
signalAvecBruit = txSignal + noiseSigma * randn(numBits, 1);

%% 3. Boucle de simulation selon la puissance du brouilleur (SJR)
berTone = zeros(length(SJR_dB), 1);
berBarrage = zeros(length(SJR_dB), 1);
puissanceRecue = zeros(length(SJR_dB), 1); % Métrique de détection (type RSSI)

P_signal = mean(abs(txSignal).^2);
t = (1:numBits)';
f_jam = 0.05; % Fréquence normalisée du brouilleur sinusoïdal

for i = 1:length(SJR_dB)
    sjr_lin = 10^(SJR_dB(i)/10);
    P_jam = P_signal / sjr_lin;   % Puissance du brouilleur

    % --- Attaque 1 : Single-Tone Jamming (Onde sinusoïdale) ---
    % Puissance moyenne d'un cos/sin d'amplitude A : A^2 / 2 => A = sqrt(2 * P_jam)
    toneJammer = sqrt(2 * P_jam) * sin(2 * pi * f_jam * t);
    rxTone = signalAvecBruit + toneJammer;
    berTone(i) = mean(bitsIn ~= (rxTone > 0));

    % --- Attaque 2 : Barrage Jamming (Bruit bande large) ---
    % Puissance moyenne d'un bruit gaussien centré d'écart-type sigma : sigma^2 = P_jam
    barrageJammer = sqrt(P_jam) * randn(numBits, 1);
    rxBarrage = signalAvecBruit + barrageJammer;
    berBarrage(i) = mean(bitsIn ~= (rxBarrage > 0));

    % --- Indicateur de détection : mesure de la puissance totale reçue ---
    puissanceRecue(i) = 10*log10(mean(abs(rxBarrage).^2));
end

%% 4. Affichage des résultats (Impact + Détection)
figure;
subplot(2,1,1);
semilogy(SJR_dB, berTone, 's-', 'LineWidth', 2, 'DisplayName', 'Single-Tone Jamming');
hold on;
semilogy(SJR_dB, berBarrage, '^-', 'LineWidth', 2, 'DisplayName', 'Barrage Jamming');
grid on;
xlabel('SJR (dB)'); ylabel('BER');
title('Scénario 1 : Impact du brouillage sur le BER sans protection');
legend('Location', 'southwest');

subplot(2,1,2);
plot(SJR_dB, puissanceRecue, 'k-o', 'LineWidth', 2);
hold on;
yline(10*log10(mean(abs(signalAvecBruit).^2)) + 3, 'r--', 'Seuil de détection (+3 dB)');
grid on;
xlabel('SJR (dB)'); ylabel('Puissance reçue (dBW)');
title('Détection d''anomalie par surveillance de puissance (type RSSI)');