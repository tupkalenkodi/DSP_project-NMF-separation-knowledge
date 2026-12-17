% MAIN ENTRY POINT
clear; clc; close all

root = fileparts(mfilename('fullpath'));
addpath(genpath(fullfile(root, 'src')), genpath(fullfile(root, 'experiments')))

cfg = config();
if ~isfolder(cfg.path.dict)
    mkdir(cfg.path.dict); % also creates the results folder
end


% run_tune = true -> tune S2 and S3 first (validation tracks, per beta and method)
% run_tune = false -> use the values of the last tuning (results/tuning.mat)
run_tune = false;

run_s0 = false;
run_s1 = false;
run_s2 = false;
run_s3 = false;

listen_s0 = true;
listen_s1 = true;
listen_s2 = true;
listen_s3 = true;

% which test track to play, and the beta of each stage (one of cfg.betas)
listen_idx = 35;
listen_beta_s1 = 1;
listen_beta_s2 = 1;
listen_beta_s3 = 0;


% wall-clock time: since the start (t0) and per stage (t)
t0 = tic;


%% TUNING
if run_tune
    fprintf('\n---- TUNING ----\n');
    t = tic;
    cfg = tune(cfg);
    print_time(t, t0)

    fprintf('\n---- TUNED SETTINGS ----\n');
    for b = 1 : numel(cfg.betas)
        p = cfg.tuned(b);
        fprintf('beta = %g\n', cfg.betas(b));
        fprintf('  SUPERVISED       n_train         = %-4d  K = %d\n', p.sup.n_train, p.sup.K);
        fprintf('  SEMI-SUPERVISED  n_train         = %-4d  K = %d\n', p.semi.n_train, p.semi.K);
        fprintf('  VIMM             viterbi_penalty = %-4g  K = %-4d  R = %d\n', p.vimm.viterbi_penalty, p.vimm.K, p.vimm.R);
        fprintf('  VUIMM            viterbi_penalty = %-4g  K = %-4d  R = %d\n', p.vuimm.viterbi_penalty, p.vuimm.K, p.vuimm.R);
    end
else
    load(fullfile(cfg.path.res, 'tuning.mat'), 'tuned');
    cfg.tuned = tuned;
end


%% S0
if run_s0
    fprintf('\n---- S0 ----\n');
    t = tic;
    res0 = s0(cfg);
    save(fullfile(cfg.path.res, 's0_test.mat'), 'res0', 'cfg');

    % medians over tracks: [vocals accomp] x [SDR SIR SAR]
    lb = median(res0.lower_bound, 3);
    ub = median(res0.upper_bound, 3);
    print_header()

    % the mixture has no artifacts, so its SAR is not meaningful
    fprintf('%-27s %6.1f %6.1f %6s %8.1f\n', 'MIXTURE', lb(1, 1), lb(1, 2), '-', lb(2, 1));
    fprintf('%-27s %6.1f %6.1f %6.1f %8.1f\n', 'ORACLE IRM', ub(1, :), ub(2, 1));
    print_time(t, t0)
end


%% S1
if run_s1
    fprintf('\n---- S1 ----\n');
    t = tic;
    res1 = s1(cfg);
    save(fullfile(cfg.path.res, 's1_test.mat'), 'res1', 'cfg');

    print_header()
    print_rows('NMF', cfg.betas, res1.nmf, res1.iters, res1.time)
    print_time(t, t0)
end


%% S2
if run_s2
    fprintf('\n---- S2 ----\n');
    t = tic;
    res2 = s2(cfg);
    save(fullfile(cfg.path.res, 's2_test.mat'), 'res2', 'cfg');

    print_header()
    print_rows('SUPERVISED', cfg.betas, res2.sup, res2.iters(:, 1, :), res2.time(:, 1, :))
    print_rows('SEMI-SUPERVISED', cfg.betas, res2.semi, res2.iters(:, 2, :), res2.time(:, 2, :))
    print_time(t, t0)
end


%% S3
if run_s3
    fprintf('\n---- S3 ----\n');
    t = tic;
    res3 = s3(cfg);
    save(fullfile(cfg.path.res, 's3_test.mat'), 'res3', 'cfg');

    print_header()
    print_rows('VIMM', cfg.betas, res3.vimm, res3.iters(:, 1, :), res3.time(:, 1, :))
    print_rows('VUIMM', cfg.betas, res3.vuimm, res3.iters(:, 2, :), res3.time(:, 2, :))
    print_time(t, t0)
end


%% LISTEN: mixture, true vocals and estimated vocals of one track
% (the stages do not save audio, so the estimates are recomputed)
if listen_s0 || listen_s1 || listen_s2 || listen_s3
    fprintf('\n---- LISTEN ----\n');
    fs = cfg.data.fs;
    out_dir = fullfile(root, 'audio');
    if ~isfolder(out_dir), mkdir(out_dir), end
    save_wav = @(x, name) audiowrite(fullfile(out_dir, [name '.wav']), x / max(abs(x)), fs);

    names = list_tracks(cfg, cfg.data.eval_subset);
    tr = load_track(cfg, cfg.data.eval_subset, names{listen_idx});
    n = numel(tr.mix);

    X = stft_spec(cfg, tr.mix);
    V = stft_spec(cfg, tr.vocals);
    A = stft_spec(cfg, tr.accomp);

    play(tr.mix, fs, ['MIXTURE  ' tr.name])
    play(tr.vocals, fs, 'TRUE VOCALS')
    save_wav(tr.mix, 'mixture')
    save_wav(tr.vocals, 'true_vocals')

    if listen_s0
        est = apply_masks(cfg, X, abs(V) .^ 2, abs(A) .^ 2, n);
        play(est(:, 1), fs, 'S0 ORACLE IRM')
        save_wav(est(:, 1), 's0_irm')
    end

    if listen_s1
        est = separate_nmf(cfg, X, listen_beta_s1, V, A, n);
        play(est(:, 1), fs, sprintf('S1 NMF  beta = %g', listen_beta_s1))
        save_wav(est(:, 1), sprintf('s1_oracle_beta%g', listen_beta_s1))
    end

    if listen_s2
        p = cfg.tuned(cfg.betas == listen_beta_s2);

        cfg.s2 = p.sup;
        est = separate_sup(cfg, X, listen_beta_s2, n);
        play(est(:, 1), fs, sprintf('S2 SUPERVISED  beta = %g', listen_beta_s2))
        save_wav(est(:, 1), sprintf('s2_supervised_beta%g', listen_beta_s2))

        cfg.s2 = p.semi;
        est = separate_semi(cfg, X, listen_beta_s2, n);
        play(est(:, 1), fs, sprintf('S2 SEMI-SUPERVISED  beta = %g', listen_beta_s2))
        save_wav(est(:, 1), sprintf('s2_semi_beta%g', listen_beta_s2))
    end

    if listen_s3
        p = cfg.tuned(cfg.betas == listen_beta_s3);
        [W_gamma, W_F0] = imm_dicts(cfg);

        cfg.s3 = p.vimm;
        est = separate_vimm(cfg, X, listen_beta_s3, W_gamma, W_F0, n);
        play(est(:, 1), fs, sprintf('S3 VIMM  beta = %g', listen_beta_s3))
        save_wav(est(:, 1), sprintf('s3_vimm_beta%g', listen_beta_s3))

        cfg.s3 = p.vuimm;
        [~, th] = separate_vimm(cfg, X, listen_beta_s3, W_gamma, W_F0, n);
        est = separate_vuimm(cfg, X, listen_beta_s3, W_gamma, W_F0, th, n);
        play(est(:, 1), fs, sprintf('S3 VUIMM  beta = %g', listen_beta_s3))
        save_wav(est(:, 1), sprintf('s3_vuimm_beta%g', listen_beta_s3))
    end
end




function print_header()
    fprintf('%-27s %6s %6s %6s %8s %6s %6s\n', ...
        '', 'SDR', 'SIR', 'SAR', 'ACC SDR', 'IT', 'SEC');
end



function print_rows(method, betas, scores, iters, time)
    scores = median(scores, 4);
    iters = mean(iters, 3);
    time = mean(time, 3);
    for b = 1 : numel(betas)
        fprintf('%-16s beta = %-3g %6.1f %6.1f %6.1f %8.1f %6.1f %6.1f\n', ...
            method, betas(b), scores(b, 1, :), scores(b, 2, 1), iters(b), time(b));
    end
end



function print_time(t, t0)
    fprintf('TIME %.1f MIN | TOTAL %.1f MIN\n', toc(t) / 60, toc(t0) / 60);
end



function play(x, fs, label)
    fprintf('%s\n', label);
    soundsc(x, fs);
    pause(numel(x) / fs + 0.5);
end
