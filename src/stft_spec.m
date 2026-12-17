% STFT, frequencies up to Nyquist (name avoids a clash with stft)
function X = stft_spec(cfg, x)
    win_len = cfg.stft.win_len;
    hop = cfg.stft.hop;
    n = numel(x);

    % zeros at both ends, so that every sample is covered by the same number of windows
    pad = win_len - hop;
    n_frames = ceil((n + 2 * pad - win_len) / hop) + 1;
    n_padded = (n_frames - 1) * hop + win_len;
    x_padded = [zeros(pad, 1); x; zeros(n_padded - n - pad, 1)];

    F = win_len / 2 + 1;
    X = zeros(F, n_frames);
    for i = 1 : n_frames
        start = (i - 1) * hop;
        frame = fft(x_padded(start + 1 : start + win_len) .* cfg.stft.window);
        X(:, i) = frame(1 : F);
    end
end
