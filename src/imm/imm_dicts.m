% the two fixed dictionaries of the IMM
function [W_gamma, W_F0] = imm_dicts(cfg)
    W_gamma = filter_dict(cfg);
    W_F0 = source_dict(cfg);
end


% fixed filter dictionary W_gamma: overlapping Hann bumps over frequency
function W_gamma = filter_dict(cfg)
    F = cfg.stft.win_len / 2 + 1;
    delta = (F - 1) / (cfg.s3.P - 1); % spacing of the bump centers

    f = (1 : F)';
    centers = 1 + (0 : cfg.s3.P - 1) * delta;
    W_gamma = cos(pi * (f - centers) / (4 * delta)) .^ 2 .* (abs(f - centers) < 2 * delta);
end


% fixed source dictionary W_F0
function W_F0 = source_dict(cfg)
    F = cfg.stft.win_len / 2 + 1;
    U = floor(12 * cfg.s3.u_st * log2(cfg.s3.f_max / cfg.s3.f_min)) + 1; % pitches
    t = (1 : cfg.stft.win_len)' / cfg.data.fs;

    W_F0 = zeros(F, U);
    for u = 1 : U
        f0 = cfg.s3.f_min * 2 ^ ((u - 1) / (12 * cfg.s3.u_st));
        h = 1 : floor((cfg.data.fs / 2) / f0); % harmonics up to Nyquist

        % KLGLOTT88 glottal model: amplitudes of the harmonics
        theta = 2 * pi * h * cfg.s3.o_q;
        c = f0 * 27/4 * ( exp(-1i * theta) ...
            + 2 * (1 + 2 * exp(-1i * theta)) ./ (1i * theta) ...
            - 6 * (1 - exp(-1i * theta)) ./ (1i * theta) .^ 2 ) ./ (1i * theta);

        % sum of the harmonics -> power spectrum (.' because c is complex)
        e = exp(1i * 2 * pi * f0 * t * h) * c.';
        E = fft(e .* cfg.stft.window);
        W_F0(:, u) = abs(E(1 : F)) .^ 2;
    end

    % normalized columns, so that H_F0 values are comparable across pitches
    W_F0 = W_F0 ./ max(W_F0, [], 1);
end
