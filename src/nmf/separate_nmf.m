% S1 separation of one track: oracle
% X, V, A: STFTs of mixture, true vocals, true accompaniment
% est: n x 2, columns: estimated vocals, estimated accompaniment
% iters, time: iterations and seconds of the fit
% n_voc: number of components assigned to the vocals -- needed to check
function [est, iters, time, n_voc] = separate_nmf(cfg, X, beta, V, A, n)
    rng(cfg.seed)
    tic;
    [W, H, cost] = beta_nmf(cfg, abs(X) .^ 2, beta);
    time = toc;
    iters = numel(cost);

    is_voc = oracle_assignment(W, H, abs(V), abs(A));
    n_voc = sum(is_voc);
    est = apply_masks(cfg, X, W(:, is_voc) * H(is_voc, :), W(:, ~is_voc) * H(~is_voc, :), n);
end


% oracle assignment of NMF components to sources
% (Virtanen paper)
function is_voc = oracle_assignment(W, H, Y_vocals, Y_accomp)
    K = size(W, 2);
    E_vocals = sum(Y_vocals(:) .^ 2);
    E_accomp = sum(Y_accomp(:) .^ 2);

    snr = zeros(2, K);
    for j = 1 : K
        Y_j = sqrt(W(:, j) * H(j, :)); % NMF is in power
        snr(1, j) = E_vocals / sum((Y_vocals(:) - Y_j(:)) .^ 2);
        snr(2, j) = E_accomp / sum((Y_accomp(:) - Y_j(:)) .^ 2);
    end
    is_voc = snr(1, :) > snr(2, :);
end
