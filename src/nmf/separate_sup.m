% S2 supervised separation of one track: W = [W_voc W_acc],
% both frozen
function [est, iters, time] = separate_sup(cfg, X, beta, n)
    K = cfg.s2.K;
    W_voc = get_dict(cfg, 'vocals', beta);
    W_acc = get_dict(cfg, 'accomp', beta);

    rng(cfg.seed)
    tic;
    [W, H, cost] = beta_nmf(cfg, abs(X) .^ 2, beta, [W_voc W_acc], true(1, 2 * K));
    time = toc;
    iters = numel(cost);

    is_voc = [true(1, K) false(1, K)]; % the first K components are vocals
    est = apply_masks(cfg, X, W(:, is_voc) * H(is_voc, :), W(:, ~is_voc) * H(~is_voc, :), n);
end
