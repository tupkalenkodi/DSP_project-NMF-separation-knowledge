% S3: source/filter IMM
% VIMM: voiced vocals only (rounds 1 and 2)
% VUIMM: voiced + unvoiced (rounds 1 and 2, then round 3)
function res = s3(cfg)
    names = list_tracks(cfg, cfg.data.eval_subset);
    n_tracks = min(cfg.data.n_tracks, numel(names));
    n_betas = numel(cfg.betas);

    res.name = names(1 : n_tracks);
    res.vimm = zeros(n_betas, 2, 3, n_tracks); % beta x [vocals accomp] x [SDR SIR SAR] x track
    res.vuimm = zeros(n_betas, 2, 3, n_tracks); % same layout
    res.iters = zeros(n_betas, 2, n_tracks); % beta x [VIMM VUIMM] x track
    res.time = zeros(n_betas, 2, n_tracks); % seconds, same layout
    
    % fixed dictionaries
    [W_gamma, W_F0] = imm_dicts(cfg);

    for i = 1 : n_tracks
        tr = load_track(cfg, cfg.data.eval_subset, names{i});
        n = numel(tr.mix);

        X = stft_spec(cfg, tr.mix);

        for b = 1 : n_betas
            beta = cfg.betas(b);

            cfg.s3 = cfg.tuned(b).vuimm;
            [vimm, th, iters, time] = separate_vimm(cfg, X, beta, W_gamma, W_F0, n);
            [vuimm, iters_3, time_3] = separate_vuimm(cfg, X, beta, W_gamma, W_F0, th, n);
            res.vuimm(b, :, :, i) = eval_track(tr, vuimm);
            res.iters(b, 2, i) = iters + iters_3;
            res.time(b, 2, i) = time + time_3;

            if ~isequal(cfg.tuned(b).vimm, cfg.tuned(b).vuimm)
                cfg.s3 = cfg.tuned(b).vimm;
                [vimm, ~, iters, time] = separate_vimm(cfg, X, beta, W_gamma, W_F0, n);
            end
            res.vimm(b, :, :, i) = eval_track(tr, vimm);
            res.iters(b, 1, i) = iters;
            res.time(b, 1, i) = time;
        end

        if cfg.print_tracks
            fprintf('%3d/%d  %s\n', i, n_tracks, tr.name);
        end
    end
end
