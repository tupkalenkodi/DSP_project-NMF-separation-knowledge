% Masking
% X: mixture STFT, n: number of samples
% est: n x 2, columns: vocals, accompaniment
function est = apply_masks(cfg, X, P_vocals, P_accomp, n)
    total = P_vocals + P_accomp + eps; % eps needed: both can be 0
    M_vocals = P_vocals ./ total;
    M_accomp = P_accomp ./ total;

    vocals = istft_spec(cfg, X .* M_vocals, n);
    accomp = istft_spec(cfg, X .* M_accomp, n);
    est = [vocals accomp];
end
