% VUIMM separation of one track (Durrieu paper)
% VIMM + round 3: continues from the VIMM parameters th + an unvoiced part
function [est, iters, time] = separate_vuimm(cfg, X, beta, W_gamma, W_F0, th, n)
    P_mix = abs(X) .^ 2;
    [F, N] = size(P_mix);

    % the unvoiced part is a column in W_F0
    W_F0 = [W_F0 ones(F, 1)];
    th.H_F0 = [th.H_F0; abs(randn(1, N))];
    tic;
    [th, cost] = fit_imm(cfg, P_mix, beta, W_gamma, W_F0, th);
    time = toc;
    iters = numel(cost);

    % vocals = filter .* source, accompaniment = W_M H_M
    P_vocals = (W_gamma * th.H_gamma * th.H_phi) .* (W_F0 * th.H_F0);
    P_accomp = th.W_M * th.H_M;
    est = apply_masks(cfg, X, P_vocals, P_accomp, n);
end
