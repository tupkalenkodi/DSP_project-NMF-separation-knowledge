% beta-divergence NMF (Fevotte paper)
% P: power spectrogram
% W: start value (default: random, s1.K components)
% frozen_W: true for the columns of W that are not updated (default: none)
function [W, H, cost] = beta_nmf(cfg, P, beta, W, frozen_W)
    [F, N] = size(P);

    if nargin < 4
        W = rand(F, cfg.s1.K);
    end
    K = size(W, 2);
    H = rand(K, N);
    if nargin < 5
        frozen_W = false(1, K);
    end
    free_W = ~frozen_W;

    P = P + eps; % P may contain exact zeros
    WH = W * H;
    cost = zeros(cfg.fit.max_iter, 1);

    for i = 1 : cfg.fit.max_iter
        % H update
        H = H .* (W' * (P .* WH .^ (beta - 2))) ./ (W' * WH .^ (beta - 1));
        WH = W * H;

        % W update, same rule, free columns only
        if any(free_W)
            H_free = H(free_W, :);
            W(:, free_W) = W(:, free_W) .* ...
                ((P .* WH .^ (beta - 2)) * H_free') ./ (WH .^ (beta - 1) * H_free');
            WH = W * H;
        end

        cost(i) = beta_div(P, WH, beta);

        % stop when the relative cost drop falls below toler
        if i > 1 && (cost(i - 1) - cost(i)) / cost(i) < cfg.fit.tol
            cost = cost(1 : i);
            break
        end
    end
end
