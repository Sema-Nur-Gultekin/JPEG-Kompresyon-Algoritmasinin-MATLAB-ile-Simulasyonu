% =========================================================================
%  JPEG Kompresyon Algoritmasının MATLAB ile Simülasyonu
% =========================================================================

clc; clear; close all;

%% 1. Görüntüyü Yükleme ve YCbCr'ye Dönüştürme
orijinal_foto = imread('resim.jpeg');

img_ycbcr = rgb2ycbcr(orijinal_foto);

% Boyutları 8'in katına tamamla (Padding)
[satir, sutun, ~] = size(img_ycbcr);
eklenecek_satir  = mod(8 - mod(satir, 8), 8);
eklenecek_sutun  = mod(8 - mod(sutun, 8), 8);
img_padded       = padarray(img_ycbcr, [eklenecek_satir eklenecek_sutun 0], 'replicate', 'post');

img_double = double(img_padded) - 128;

%% 2. Kuantizasyon Matrisleri ve Kalite Faktörü

% Parlaklık kanalı (Y) için standart JPEG matrisi
Q_Luma = [16 11 10 16 24  40  51  61;
          12 12 14 19 26  58  60  55;
          14 13 16 24 40  57  69  56;
          14 17 22 29 51  87  80  62;
          18 22 37 56 68 109 103  77;
          24 35 55 64 81 104 113  92;
          49 64 78 87 103 121 120 101;
          72 92 95 98 112 100 103  99];

% Renk kanalları (Cb, Cr) için standart JPEG matrisi
Q_Chroma = [17 18 24 47 99 99 99 99;
            18 21 26 66 99 99 99 99;
            24 26 56 99 99 99 99 99;
            47 66 99 99 99 99 99 99;
            99 99 99 99 99 99 99 99;
            99 99 99 99 99 99 99 99;
            99 99 99 99 99 99 99 99;
            99 99 99 99 99 99 99 99];

% Kalite: 1 (en düşük) → 100 (en yüksek)
kalite = 15;

if kalite < 50
    S = 5000 / kalite;
else
    S = 200 - 2 * kalite;
end

Q_L_olcekli = max(1, floor((S * Q_Luma   + 50) / 100));
Q_C_olcekli = max(1, floor((S * Q_Chroma + 50) / 100));

%% 3. Kanalları Ayırma
Y  = img_double(:, :, 1);
Cb = img_double(:, :, 2);
Cr = img_double(:, :, 3);

%% 4. Fonksiyon Tanımları
dct_fonk  = @(blok) dct2(blok.data);
idct_fonk = @(blok) idct2(blok.data);

q_luma_fonk    = @(blok) round(blok.data ./ Q_L_olcekli);
iq_luma_fonk   = @(blok) blok.data .* Q_L_olcekli;

q_chroma_fonk  = @(blok) round(blok.data ./ Q_C_olcekli);
iq_chroma_fonk = @(blok) blok.data .* Q_C_olcekli;

%% 5. Kompresyon ve Geri Çözme

% Y kanalı
Y_dct = blockproc(Y,      [8 8], dct_fonk);
Y_q   = blockproc(Y_dct,  [8 8], q_luma_fonk);
Y_iq  = blockproc(Y_q,    [8 8], iq_luma_fonk);
Y_rec = blockproc(Y_iq,   [8 8], idct_fonk);

% Cb kanalı
Cb_dct = blockproc(Cb,     [8 8], dct_fonk);
Cb_q   = blockproc(Cb_dct, [8 8], q_chroma_fonk);
Cb_iq  = blockproc(Cb_q,   [8 8], iq_chroma_fonk);
Cb_rec = blockproc(Cb_iq,  [8 8], idct_fonk);

% Cr kanalı
Cr_dct = blockproc(Cr,     [8 8], dct_fonk);
Cr_q   = blockproc(Cr_dct, [8 8], q_chroma_fonk);
Cr_iq  = blockproc(Cr_q,   [8 8], iq_chroma_fonk);
Cr_rec = blockproc(Cr_iq,  [8 8], idct_fonk);

%% 6. Görüntüyü Yeniden Birleştirme
img_reconstructed = cat(3, Y_rec, Cb_rec, Cr_rec) + 128;
img_reconstructed = uint8(max(min(img_reconstructed, 255), 0));
img_ycbcr_son     = img_reconstructed(1:satir, 1:sutun, :);
son_foto          = ycbcr2rgb(img_ycbcr_son);

%% 7. Görüntüleme
psnr_degeri = psnr(son_foto, orijinal_foto);
fprintf('PSNR: %.2f dB\n', psnr_degeri);

figure('Name', 'JPEG Kompresyon Simülasyonu', 'Position', [100, 100, 1100, 500]);

subplot(1, 2, 1);
imshow(orijinal_foto);
title('Orijinal Görüntü');

subplot(1, 2, 2);
imshow(son_foto);
title(sprintf('Komprese Edilmiş  |  Kalite: %d  |  PSNR: %.2f dB', kalite, psnr_degeri));