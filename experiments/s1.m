% S1: oracle NMF,
% with components grouped by oracle assignment
function res = s1(cfg)
    names = list_tracks(cfg, cfg.data.eval_subset);
    n_tracks = min(cfg.data.n_tracks, numel(names));
    n_betas = numel(cfg.betas);

    res.name = names(1 : n_tracks);
    res.nmf = zeros(n_betas, 2, 3, n_tracks); % beta x [vocals accomp] x [SDR SIR SAR] x track
    res.n_voc = zeros(n_betas, 1, n_tracks); % components assigned to the vocals
    res.iters = zeros(n_betas, 1, n_tracks); % beta x 1 method x track
    res.time = zeros(n_betas, 1, n_tracks); % seconds, same layout

    for i = 1 : n_tracks
        tr = load_track(cfg, cfg.data.eval_subset, names{i});
        n = numel(tr.mix);

        X = stft_spec(cfg, tr.mix);
        V = stft_spec(cfg, tr.vocals);
        A = stft_spec(cfg, tr.accomp);

        for b = 1 : n_betas
            [est, res.iters(b, 1, i), res.time(b, 1, i), res.n_voc(b, 1, i)] = ...
                separate_nmf(cfg, X, cfg.betas(b), V, A, n);
            res.nmf(b, :, :, i) = eval_track(tr, est);
        end

        if cfg.print_tracks
            fprintf('%3d/%d  %s\n', i, n_tracks, tr.name);
        end
    end
end
