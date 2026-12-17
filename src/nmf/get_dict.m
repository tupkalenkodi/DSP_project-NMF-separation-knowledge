% dictionary of one source: loaded from disk, or learned and saved
function W = get_dict(cfg, source, beta)
    f = fullfile(cfg.path.dict, sprintf('%s_K%d_b%g_n%d_it%d_tol%g_s%d.mat', ...
        source, cfg.s2.K, beta, cfg.s2.n_train, cfg.fit.max_iter, cfg.fit.tol, cfg.seed));
    if isfile(f)
        load(f, 'W');
    else
        tic;
        [W, iters] = learn_dict(cfg, source, beta);
        time = toc;
        save(f, 'W', 'iters', 'time');
    end
end


% learns the s2.K templates of one source ('vocals' or 'accomp')
% from n_train training songs (Smaragdis paper)
function [W, iters] = learn_dict(cfg, source, beta)
    names = list_tracks(cfg, 'train');

    % random order (fixed seed)
    rng(cfg.seed)
    names = names(randperm(numel(names)));

    P = cell(1, cfg.s2.n_train);
    for i = 1 : cfg.s2.n_train
        tr = load_track(cfg, 'train', names{i});
        P{i} = abs(stft_spec(cfg, tr.(source))) .^ 2;
    end
    P_train = [P{:}]; % one long stacked as cols spectrogram

    W = rand(size(P_train, 1), cfg.s2.K);
    [W, ~, cost] = beta_nmf(cfg, P_train, beta, W);
    iters = numel(cost);
end
