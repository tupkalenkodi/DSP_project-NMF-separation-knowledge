% VIMM separation of one track (Durrieu paper)
% round 1 -> melody (Viterbi) -> H_F0 restricted to the melody -> round 2
% th: fitted parameters
% H_F0_1, xi: pitch activations of round 1 and the melody found in them
function [est, th, iters, time, H_F0_1, xi] = separate_vimm(cfg, X, beta, W_gamma, W_F0, n)
    P_mix = abs(X) .^ 2;
    [F, N] = size(P_mix);
    U = size(W_F0, 2);

    % round 1: random start
    rng(cfg.seed)
    th = random_start(cfg, F, N, U);
    tic;
    [th, cost] = fit_imm(cfg, P_mix, beta, W_gamma, W_F0, th);
    time = toc;
    iters = numel(cost);


    % melody, and H_F0 kept within half a semitone of it
    H_F0_1 = th.H_F0;
    xi = melody_viterbi(cfg, H_F0_1);
    H_F0 = H_F0_1 .* (abs((1 : U)' - xi) < cfg.s3.u_st / 2);

    % silence: keep the loudest frames holding voice_energy of the voice energy
    energy = sum((W_gamma * th.H_gamma * th.H_phi) .* (W_F0 * H_F0), 1);
    [energy_sorted, order] = sort(energy, 'descend');
    n_voiced = find(cumsum(energy_sorted) >= cfg.s3.voice_energy * sum(energy), 1);
    H_F0(:, order(n_voiced + 1 : end)) = 0;


    % round 2: H_F0 starts from the melody, everything else is random again
    th = random_start(cfg, F, N, U);
    th.H_F0 = H_F0;
    tic;
    [th, cost] = fit_imm(cfg, P_mix, beta, W_gamma, W_F0, th);
    time = time + toc;
    iters = iters + numel(cost);

    % vocals = filter .* source, accompaniment = W_M H_M
    P_vocals = (W_gamma * th.H_gamma * th.H_phi) .* (W_F0 * th.H_F0);
    P_accomp = th.W_M * th.H_M;
    est = apply_masks(cfg, X, P_vocals, P_accomp, n);
end


% random start values: absolute value of a standard normal
function th = random_start(cfg, F, N, U)
    th.H_F0 = abs(randn(U, N));
    th.H_phi = abs(randn(cfg.s3.K, N));
    th.H_gamma = abs(randn(cfg.s3.P, cfg.s3.K));
    th.W_M = abs(randn(F, cfg.s3.R));
    th.H_M = abs(randn(cfg.s3.R, N));
end


% melody by Viterbi smoothing: xi(n) is the pitch index in frame n
function xi = melody_viterbi(cfg, H_F0)
    [U, N] = size(H_F0);

    % each frame normalized to a distribution
    log_P = log(H_F0 ./ sum(H_F0, 1) + realmin);

    % transitions
    u = (1 : U)';
    log_T = -cfg.s3.viterbi_penalty * round(abs(u - u') / cfg.s3.u_st);
    log_T = log_T - log(sum(exp(log_T), 2));

    % forward pass: best score of a path ending in each pitch,
    % and where it came from
    score = log_P(:, 1);
    from = zeros(U, N);
    for n = 2 : N
        [best, from(:, n)] = max(score + log_T, [], 1);
        score = best' + log_P(:, n);
    end

    % backtrack
    xi = zeros(1, N);
    [~, xi(N)] = max(score);
    for n = N : -1 : 2
        xi(n - 1) = from(xi(n), n);
    end
end
