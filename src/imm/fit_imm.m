% IMM parameter estimation: learns H_F0, H_phi, H_M, H_gamma, W_M
% (Durrieu paper)
function [th, cost] = fit_imm(cfg, P_mix, beta, W_gamma, W_F0, th)
    P_mix = P_mix + eps; % P_mix may contain exact zeros 
    % (without it gives inf in beta_div values)
    cost = zeros(cfg.fit.max_iter, 1);

    S_phi = W_gamma * th.H_gamma * th.H_phi;
    S_F0 = W_F0 * th.H_F0;
    S_M = th.W_M * th.H_M;
    S_X = S_phi .* S_F0 + S_M;

    for i = 1 : cfg.fit.max_iter
        % H_F0
        [num, den] = update_terms(P_mix, S_X, beta);
        th.H_F0 = th.H_F0 .* (W_F0' * (S_phi .* num)) ./ (W_F0' * (S_phi .* den));
        S_F0 = W_F0 * th.H_F0;
        S_X = S_phi .* S_F0 + S_M;

        % H_phi (eps: in silent frames S_F0 is 0)
        [num, den] = update_terms(P_mix, S_X, beta);
        W_phi = W_gamma * th.H_gamma;
        th.H_phi = th.H_phi .* (W_phi' * (S_F0 .* num) + eps) ./ (W_phi' * (S_F0 .* den) + eps);
        S_phi = W_phi * th.H_phi;
        S_X = S_phi .* S_F0 + S_M;

        % H_M
        [num, den] = update_terms(P_mix, S_X, beta);
        th.H_M = th.H_M .* (th.W_M' * num) ./ (th.W_M' * den);
        S_M = th.W_M * th.H_M;
        S_X = S_phi .* S_F0 + S_M;

        % H_gamma
        [num, den] = update_terms(P_mix, S_X, beta);
        th.H_gamma = th.H_gamma .* (W_gamma' * (S_F0 .* num) * th.H_phi') ...
            ./ (W_gamma' * (S_F0 .* den) * th.H_phi');
        S_phi = W_gamma * th.H_gamma * th.H_phi;
        S_X = S_phi .* S_F0 + S_M;

        % W_M
        [num, den] = update_terms(P_mix, S_X, beta);
        th.W_M = th.W_M .* (num * th.H_M') ./ (den * th.H_M');
        S_M = th.W_M * th.H_M;

        % normalization as in the reference code
        scale = sum(th.H_gamma, 1);
        th.H_gamma = th.H_gamma ./ scale;
        th.H_phi = th.H_phi .* scale';
        scale = sum(th.H_phi, 1);
        th.H_phi = th.H_phi ./ scale;
        th.H_F0 = th.H_F0 .* scale;

        S_phi = W_gamma * th.H_gamma * th.H_phi;
        S_F0 = W_F0 * th.H_F0;
        S_X = S_phi .* S_F0 + S_M;

        cost(i) = beta_div(P_mix, S_X, beta);

        % stop when the relative cost drop falls below tol
        if i > 1 && (cost(i - 1) - cost(i)) / cost(i) < cfg.fit.tol
            cost = cost(1 : i);
            break
        end
    end
end


% shared factors
function [num, den] = update_terms(P_mix, S_X, beta)
    num = P_mix .* S_X .^ (beta - 2);
    den = S_X .^ (beta - 1);
end
