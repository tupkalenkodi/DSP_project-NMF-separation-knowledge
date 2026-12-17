% S2: NMF + 
% supervised: W = [W_voc W_acc], both frozen
% semi-supervised: W = [W_voc W_free], W_voc frozen
function res = s2(cfg)
    names = list_tracks(cfg, cfg.data.eval_subset);
    n_tracks = min(cfg.data.n_tracks, numel(names));
    n_betas = numel(cfg.betas);

    res.name = names(1 : n_tracks);
    res.sup = zeros(n_betas, 2, 3, n_tracks); % beta x [vocals accomp] x [SDR SIR SAR] x track
    res.semi = zeros(n_betas, 2, 3, n_tracks); 
    res.iters = zeros(n_betas, 2, n_tracks); % beta x [sup semi] x track
    res.time = zeros(n_betas, 2, n_tracks); % seconds, same layout

    for i = 1 : n_tracks
        tr = load_track(cfg, cfg.data.eval_subset, names{i});
        n = numel(tr.mix);

        X = stft_spec(cfg, tr.mix);

        for b = 1 : n_betas
            beta = cfg.betas(b);

            cfg.s2 = cfg.tuned(b).sup;
            [est, res.iters(b, 1, i), res.time(b, 1, i)] = separate_sup(cfg, X, beta, n);
            res.sup(b, :, :, i) = eval_track(tr, est);

            cfg.s2 = cfg.tuned(b).semi;
            [est, res.iters(b, 2, i), res.time(b, 2, i)] = separate_semi(cfg, X, beta, n);
            res.semi(b, :, :, i) = eval_track(tr, est);
        end

        if cfg.print_tracks
            fprintf('%3d/%d  %s\n', i, n_tracks, tr.name);
        end
    end
end
