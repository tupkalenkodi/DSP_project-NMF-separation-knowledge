% inverse STFT, n: number of samples of the signal
function x = istft_spec(cfg, X, n)
    win_len = cfg.stft.win_len;
    hop = cfg.stft.hop;
    window = cfg.stft.window;
    n_frames = size(X, 2);

    x_padded = zeros((n_frames - 1) * hop + win_len, 1);
    for i = 1 : n_frames
        start = (i - 1) * hop;
        idx = start + 1 : start + win_len;
        % symmetric: X holds only the frequencies up to Nyquist
        frame = ifft(X(:, i), win_len, 'symmetric');
        % windowed again: the overlapping sinebell ^ 2 sum up to a constant
        x_padded(idx) = x_padded(idx) + frame .* window;
    end
    x_padded = x_padded / (sum(window .^ 2) / hop);

    % remove the padding
    pad = win_len - hop;
    x = x_padded(pad + 1 : pad + n);
end
