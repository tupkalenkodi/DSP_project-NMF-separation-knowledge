% all settings of the project
function cfg = config()
    % paths
    cfg.path.root = fileparts(mfilename('fullpath'));
    cfg.path.data = fullfile(cfg.path.root, '..', 'data');
    cfg.path.res = fullfile(cfg.path.root, 'results');
    cfg.path.dict = fullfile(cfg.path.res, 'dicts');


    cfg.seed = 1;
    cfg.print_tracks = true; % print a line per track (switched off while tuning)


    % data
    cfg.data.fs = 44100;
    cfg.data.slice_len = 10; % length of the part of the track we test on
    cfg.data.n_tracks = Inf; % tracks evaluated per subset, Inf -> all

    % validation: valid_frac of the train folder
    cfg.data.valid_frac = 0.4;

    % subset the experiments evaluate on
    cfg.data.eval_subset = 'test';


    % STFT (Durrieu paper)
    cfg.stft.win_len = 2048; % 46.44 ms
    cfg.stft.hop = cfg.stft.win_len / 8; % 5.8 ms
    cfg.stft.window = sin(pi * (0 : cfg.stft.win_len - 1)' / cfg.stft.win_len); % sinebell


    % fitting, shared by S1, S2 and S3
    cfg.betas = [0 0.5 1 2]; 
    cfg.fit.max_iter = 50; % (Durrieu paper)
    cfg.fit.tol = 1e-4; % stop when the relative cost drop falls below


    % S1
    cfg.s1.K = 300; % components of the mixture


    % S2
    cfg.s2.K = 15; % templates per source: TUNED
    cfg.s2.n_train = 60; % training songs: TUNED (60 while K is searched)


    % S3
    cfg.s3.f_min = 100; % F0 range in Hz
    cfg.s3.f_max = 800;
    cfg.s3.u_st = 20; % F0 steps per semitone
    cfg.s3.o_q = 0.5; % KLGLOTT88
    cfg.s3.P = 30; % Hann bumps in W_gamma
    cfg.s3.K = 10; % filter shapes in H_gamma (Durrieu paper)
    cfg.s3.R = 40; % accompaniment components in W_M: TUNED
    cfg.s3.viterbi_penalty = 1; % cost of a melody jump, per semitone: TUNED
    cfg.s3.voice_energy = 0.9995; % share of the voice energy kept


    % tuning: values to try, one setting at a time, separately for each beta and method
    cfg.tune.s2.K = [5 10 30 50 100 200 300];
    cfg.tune.s2.n_train = [5 10 20 30 40 60]; % at most 60: the rest is for validation
    cfg.tune.s3.R = [1 5 10 20 32 40 50 70 100 200]; % (Durrieu paper)
    cfg.tune.s3.viterbi_penalty = [0 0.5 1 2 5];

    % settings per beta and method: tuned(b) belongs to betas(b)
    % all start with the values above, tuning overwrites
    cfg.tuned = repmat(struct('sup', cfg.s2, 'semi', cfg.s2, ...
        'vimm', cfg.s3, 'vuimm', cfg.s3), 1, numel(cfg.betas));
end
