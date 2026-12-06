% =========================================================================
% ÉTAPE 4 : Classification du type de brouillage par Machine Learning
% =========================================================================
clear; clc; close all;

rng(42); % Reproductibilité

%% 1. Génération de la base de données d'entraînement (Dataset)
numSamples = 1500;  % 500 exemples par classe
N = 1000;           % Taille de chaque bloc de signal

X = zeros(numSamples, 2); % Features : [Ecart-type, Max FFT]
Y = zeros(numSamples, 1); % Labels : 0 = Propre, 1 = Tone, 2 = Barrage

EbNo_dB = 10;
EbNo_lin = 10^(EbNo_dB/10);
noiseSigma = sqrt(1 / (2 * EbNo_lin));
t = (1:N)';

for i = 1:numSamples
    typeSignal = mod(i, 3); % Alternance 0, 1, 2

    % Signal utile de base (BPSK puissance 1) + Bruit AWGN
    bits = randi([0 1], N, 1);
    s = 2*bits - 1;
    rx = s + noiseSigma * randn(N, 1);

    if typeSignal == 1 % Tone Jamming
        rx = rx + 2 * cos(2*pi*0.1*t);
    elseif typeSignal == 2 % Barrage Jamming
        rx = rx + 2 * randn(N, 1);
    end

    % --- Extraction des caractéristiques (Feature Extraction) ---
    feat_std = std(rx);                      % Feature 1 : Écart-type
    fft_vals = abs(fft(rx));
    feat_max_fft = max(fft_vals(2:floor(N/2))); % Feature 2 : Max du spectre FFT

    X(i, :) = [feat_std, feat_max_fft];
    Y(i) = typeSignal;
end

%% 2. Séparation Apprentissage (80%) / Test (20%) stratifiée
X_train = []; Y_train = [];
X_test  = []; Y_test  = [];

classes = [0, 1, 2];
for c = classes
    idx = find(Y == c);
    idx = idx(randperm(length(idx)));
    nTrain = round(0.8 * length(idx));

    X_train = [X_train; X(idx(1:nTrain), :)]; %#ok<AGROW>
    Y_train = [Y_train; Y(idx(1:nTrain))];    %#ok<AGROW>
    X_test  = [X_test;  X(idx(nTrain+1:end), :)]; %#ok<AGROW>
    Y_test  = [Y_test;  Y(idx(nTrain+1:end))];    %#ok<AGROW>
end

%% 3. Entraînement d'un classifieur simple (Arbre de décision binaire / seuils)
% Modèle interprétable basé sur les 2 features [EcartType, MaxFFT] :
% - Le Tone Jamming crée un fort pic spectral (MaxFFT élevé)
% - Le Barrage Jamming augmente fortement l'écart-type sans pic dominant
% - Le signal Propre a un écart-type et un MaxFFT modérés

% Optimisation simple de seuils sur X_train pour maximiser la précision entraînement
bestAccTrain = -1;
bestSeuilStd = 1.5;
bestSeuilFft = 200;

stdCandidates = linspace(min(X_train(:,1)), max(X_train(:,1)), 60);
fftCandidates = linspace(min(X_train(:,2)), max(X_train(:,2)), 60);

for sStd = stdCandidates
    for sFft = fftCandidates
        predTrain = zeros(size(Y_train));
        isTone = X_train(:,2) > sFft;
        isBarrage = (~isTone) & (X_train(:,1) > sStd);
        predTrain(isTone) = 1;
        predTrain(isBarrage) = 2;

        acc = mean(predTrain == Y_train);
        if acc > bestAccTrain
            bestAccTrain = acc;
            bestSeuilStd = sStd;
            bestSeuilFft = sFft;
        end
    end
end

%% 4. Évaluation sur le jeu de test
Y_pred = zeros(size(Y_test));
isToneTest = X_test(:,2) > bestSeuilFft;
isBarrageTest = (~isToneTest) & (X_test(:,1) > bestSeuilStd);
Y_pred(isToneTest) = 1;
Y_pred(isBarrageTest) = 2;

accuracy = mean(Y_pred == Y_test) * 100;

fprintf('=== RÉSULTATS CLASSIFICATION MACHINE LEARNING ===\n');
fprintf('Seuil MaxFFT retenu    : %.2f\n', bestSeuilFft);
fprintf('Seuil Ecart-type retenu: %.4f\n', bestSeuilStd);
fprintf('Précision globale (test): %.2f%%\n\n', accuracy);

% Calcul manuel de la matrice de confusion (lignes = vraies classes, colonnes = prédictions)
cm = zeros(3, 3);
for r = 1:3
    for cIdx = 1:3
        cm(r, cIdx) = sum((Y_test == classes(r)) & (Y_pred == classes(cIdx)));
    end
end
disp('Matrice de confusion (Lignes: Vrai [0,1,2] | Colonnes: Prédit [0,1,2]) :');
disp(cm);

% Affichage graphique de la matrice de confusion
figure;
imagesc(cm);
colorbar;
colormap(parula);
classNames = {'Propre', 'Tone Jamming', 'Barrage Jamming'};
set(gca, 'XTick', 1:3, 'XTickLabel', classNames, ...
         'YTick', 1:3, 'YTickLabel', classNames);
xlabel('Classe prédite');
ylabel('Classe réelle');
title(sprintf('Matrice de confusion (Précision : %.2f%%)', accuracy));

for r = 1:3
    for cIdx = 1:3
        val = cm(r, cIdx);
        txtColor = 'w';
        if val < max(cm(:)) * 0.5
            txtColor = 'k';
        end
        text(cIdx, r, num2str(val), 'HorizontalAlignment', 'center', ...
             'FontWeight', 'bold', 'Color', txtColor);
    end
end

% Visualisation dans l'espace des caractéristiques + frontières de décision
figure;
hold on;
plot(X_test(Y_test==0, 1), X_test(Y_test==0, 2), 'go', 'DisplayName', 'Propre');
plot(X_test(Y_test==1, 1), X_test(Y_test==1, 2), 'bs', 'DisplayName', 'Tone Jamming');
plot(X_test(Y_test==2, 1), X_test(Y_test==2, 2), 'r^', 'DisplayName', 'Barrage Jamming');

% Tracer les frontières de décision
xline(bestSeuilStd, 'k--', 'LineWidth', 1.5, 'DisplayName', 'Seuil Écart-type');
yline(bestSeuilFft, 'm--', 'LineWidth', 1.5, 'DisplayName', 'Seuil Pic FFT');

xlabel('Feature 1 : Écart-type');
ylabel('Feature 2 : Pic FFT');
title('Séparation des attaques dans l''espace des caractéristiques');
legend('Location', 'best');
grid on;
hold off;