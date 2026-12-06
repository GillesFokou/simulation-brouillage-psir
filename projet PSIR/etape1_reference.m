% =========================================================================
% ÉTAPE 1 : Chaîne de communication BPSK de base sous canal AWGN
% =========================================================================
clear; clc; close all;

%% 1. Paramètres de simulation
numBits = 1e5;             % Nombre de bits à transmettre
EbNo_dB = 0:2:10;          % Rapport Énergie par bit / Densité spectrale de bruit (dB)

%% 2. Génération des données et Modulation BPSK
bitsIn = randi([0 1], numBits, 1);
txSignal = 2*bitsIn - 1;   % Mapping : 0 -> -1, 1 -> +1 (puissance moyenne = 1)

%% 3. Boucle de simulation sur le niveau de bruit
berList = zeros(length(EbNo_dB), 1);

for i = 1:length(EbNo_dB)
    EbNo_lin = 10^(EbNo_dB(i)/10);
    % Pour BPSK réel (1 bit/symbole, Es = Eb) : SNR = Eb/N0, variance bruit sigma^2 = 1 / (2 * Eb/N0)
    noiseSigma = sqrt(1 / (2 * EbNo_lin));
    noise = noiseSigma * randn(size(txSignal));

    rxSignal = txSignal + noise;         % Canal AWGN
    bitsOut = rxSignal > 0;              % Démodulation BPSK (0 -> false, 1 -> true)
    berList(i) = mean(bitsIn ~= bitsOut); % Calcul du BER
end

%% 4. Affichage des résultats
figure;
semilogy(EbNo_dB, berList, 'o-', 'LineWidth', 2, 'DisplayName', 'Simulation BPSK');
hold on;
EbNo_lin_all = 10.^(EbNo_dB/10);
berTheory = 0.5 * erfc(sqrt(EbNo_lin_all)); % Formule théorique exacte BPSK AWGN
semilogy(EbNo_dB, berTheory, 'r--', 'LineWidth', 1.5, 'DisplayName', 'Théorie BPSK');
grid on;
xlabel('E_b/N_0 (dB)');
ylabel('Taux d''erreur binaire (BER)');
title('Scénario 0 : Performance de la chaîne de base (Sans brouillage)');
legend('Location', 'southwest');