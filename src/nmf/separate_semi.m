% S2 semi-supervised separation of one track: W = [W_voc W_free],
% only W_voc frozen
function [est, iters, time] = separate_semi(cfg, X, beta, n)
    K = cfg.s2.K;
    W_voc = get_dict(cfg, 'vocals', beta);

    rng(cfg.seed)
    W_free = rand(size(X, 1), K);
    is_voc = [true(1, K) false(1, K)]; % the first K components are vocals

    tic;
    [W, H, cost] = beta_nmf(cfg, abs(X) .^ 2, beta, [W_voc W_free], is_voc);
    time = toc;
    iters = numel(cost);

    est = apply_masks(cfg, X, W(:, is_voc) * H(is_voc, :), W(:, ~is_voc) * H(~is_voc, :), n);
end
