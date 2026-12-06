% =========================================================================
% ÉTAPE 3 : Contre-mesure par étalement de spectre DSSS face au brouillage
% =========================================================================
clear; clc; close all;

%% 1. Paramètres
numBits = 2e4;
SF = 16;                       % Facteur d'étalement (Spreading Factor = 16 chips/bit)
EbNo_dB = 8;
SJR_dB = -15:2:10;

%% 2. Génération des données et Code Pseudo-Aléatoire (PN)
bitsIn = randi([0 1], numBits, 1);
txBPSK = 2*bitsIn - 1;

% Séquence d'étalement PN (-1 / +1) connue de l'émetteur et du récepteur
pnCode = 2*randi([0 1], SF, 1) - 1;

% Étalement du signal (produit de Kronecker)
txDSSS = kron(txBPSK, pnCode);
P_signal = mean(abs(txDSSS).^2);

%% 3. Simulation avec et sans protection DSSS face au Barrage Jamming
berSansProtection = zeros(length(SJR_dB), 1);
berAvecDSSS = zeros(length(SJR_dB), 1);

% Écart-type du bruit AWGN sans DSSS (1 échantillon/bit, puissance signal = 1)
EbNo_lin = 10^(EbNo_dB/10);
noiseSigma_noProt = sqrt(1 / (2 * EbNo_lin));

% Écart-type du bruit AWGN par chip avec DSSS :
% SNR par chip = (Eb/N0) / SF => en dB : EbNo_dB - 10*log10(SF)
snrChip_lin = 10^((EbNo_dB - 10*log10(SF))/10);
noiseSigma_dsss = sqrt(1 / (2 * snrChip_lin));

for i = 1:length(SJR_dB)
    sjr_lin = 10^(SJR_dB(i)/10);
    P_jam = P_signal / sjr_lin;

    % --- Cas A : Sans DSSS ---
    awgnNoProt = noiseSigma_noProt * randn(numBits, 1);
    rxNoProt = txBPSK + awgnNoProt + sqrt(P_jam)*randn(numBits, 1);
    berSansProtection(i) = mean(bitsIn ~= (rxNoProt > 0));

    % --- Cas B : Avec DSSS ---
    awgnDSSS = noiseSigma_dsss * randn(numBits*SF, 1);
    rxDSSS = txDSSS + awgnDSSS + sqrt(P_jam)*randn(numBits*SF, 1);

    % Désétalement au récepteur (corrélation avec le code PN)
    rxMatrix = reshape(rxDSSS, SF, numBits);
    despreadSignal = (pnCode' * rxMatrix)' / SF;

    berAvecDSSS(i) = mean(bitsIn ~= (despreadSignal > 0));
end

%% 4. Comparaison des performances
figure;
semilogy(SJR_dB, berSansProtection, 'r-o', 'LineWidth', 2, 'DisplayName', 'Sans protection (BPSK)');
hold on;
semilogy(SJR_dB, berAvecDSSS, 'g-s', 'LineWidth', 2, 'DisplayName', ['Avec protection DSSS (SF = ' num2str(SF) ')']);
grid on;
xlabel('SJR (dB)'); ylabel('BER');
title('Scénario 2 : Gain de résilience apporté par le DSSS');
legend('Location', 'southwest');