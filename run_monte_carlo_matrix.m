%% ========================================================================
%% 🎲 [MATRIX ALL-CASES TRIUMPH] run_monte_carlo_matrix.m
%% 分布内生自适应版：阈值后验分布 + Otsu 信任度门控 + 安全底线退守
%%
%% 核心原则：
%% 1. 不使用 baseline_threshold = 0.820；
%% 2. 不使用 ROC-Youden 监督标签强行定标；
%% 3. 不使用 [0.720,0.850] 之类人工裁剪；
%% 4. 不使用单个 t_opt 作为最终诊断阈值；
%% 5. 每个支座、每个工况均由健康基准分布与当前测试分布共同生成阈值后验；
%% 6. PoD 由阈值后验积分得到：PoD = E_T[P(alpha < T)]。
%% ========================================================================
clear; clc; close all;

project_root = fileparts(mfilename('fullpath'));
if isempty(project_root), project_root = pwd; end
cd(project_root);
addpath(genpath(project_root));

n_runs = 10;

if ~exist('data_cache', 'dir'), mkdir('data_cache'); end
if ~exist('figures', 'dir'), mkdir('figures'); end

seeds_pool = [42, 101, 202, 303, 404, 505, 606, 707, 808, 909];

%% 🌟 全工况物理真值矩阵
cases_true = { ...
    [1.00,   1.00,   1.00,   1.00],   ... % Case 1：完美健康工况
    [0.65,   1.00,   1.00,   1.00],   ... % Case 2：纯净单损伤工况
    [0.65,   1.00,   1.00,   0.60],   ... % Case 3：纯净双损伤工况
    [0.6421, 0.7394, 0.9248, 0.6613]  ... % Case 4：复杂多损伤工况
};

case_names = { ...
    '完美健康工况 (Case 1)', ...
    '纯净单损工况 (Case 2)', ...
    '纯净双损工况 (Case 3)', ...
    '复杂多损工况 (Case 4)' ...
};

n_cases = numel(cases_true);
n_dof = numel(cases_true{1});

all_cases_mean_adapt      = zeros(n_cases, n_dof);
all_cases_CI_lower        = zeros(n_cases, n_dof);
all_cases_CI_upper        = zeros(n_cases, n_dof);
all_cases_AUC             = zeros(n_cases, n_dof);
all_cases_threshold_mean  = zeros(n_cases, n_dof);
all_cases_threshold_low   = zeros(n_cases, n_dof);
all_cases_threshold_high  = zeros(n_cases, n_dof);
all_cases_info_strength   = zeros(n_cases, n_dof);

samples_by_case_run = cell(n_cases, n_runs);
threshold_particles_by_case = cell(n_cases, n_dof);
info_particles_by_case = cell(n_cases, n_dof);

total_tic = tic;

%% =========================================================================
%% 🔄 多工况贝叶斯反演与缓存链
%% =========================================================================
for i_case = 1:n_cases
    fprintf('\n🎬 正在加载/生成数值试验：【%s】\n', case_names{i_case});
    alpha_true = cases_true{i_case}; 

    save('data_cache/loop_env.mat', 'seeds_pool', 'n_runs', 'alpha_true', 'i_case');

   for i_run = 1:n_runs
    current_seed = seeds_pool(i_run);
    save('data_cache/current_run.mat', 'i_run', 'current_seed');

    sample_file = sprintf('data_cache/case_%d_run_%d_samples.mat', i_case, i_run);

    % ---------- 自适应加载/生成 ----------
    try
        post_samples = loadPostSamplesAuto({sample_file});
        fprintf('   ✅ 已读取缓存：Case %d | Run %d\n', i_case, i_run);
    catch
        fprintf('   🔁 正在反演：Case %d | Run %d | Seed %d\n', i_case, i_run, current_seed);
        [exp_freq, ~] = predictKriging(alpha_true);   % 您的观测生成函数
        bridge_bayesian_inversion;                     % 您的 MCMC 反演

        % 从反演输出的默认位置加载后验样本
        post_samples = loadPostSamplesAuto({ ...
            fullfile('figures', 'MCMC_final_table.mat'), ...
            fullfile('my_figures', 'MCMC_final_table.mat'), ...
            'MCMC_final_table.mat' ...
        });

        save(sample_file, 'post_samples');
        fprintf('   💾 已缓存：%s\n', sample_file);
    end

    samples_by_case_run{i_case, i_run} = post_samples;
end

%% =========================================================================
%% 🧠 健康基准分布：Case 1 只作为物理参考分布，不提供任何人工阈值
%% =========================================================================
baseline_runs = samples_by_case_run(1, :);
baseline_samples = vertcat(baseline_runs{:});

%% =========================================================================
%% 🧠 分布内生诊断：阈值后验粒子 + Otsu 信任度门控
%% =========================================================================
fig_roc = builtin('figure', 'Color', 'w', 'Position', [100, 100, 980, 760]);
roc_colors = lines(n_cases);

for i_case = 1:n_cases
    test_runs = samples_by_case_run(i_case, :);
    test_samples = vertcat(test_runs{:});

    PoD_data_adapt = zeros(n_runs, n_dof);

    subplot(2, 2, i_case);
    builtin('plot', [0 1], [0 1], 'k--', 'LineWidth', 1.1); hold on;

    for j = 1:n_dof
        sub_base = baseline_samples(:, j);
        sub_test = test_samples(:, j);

        %% 阈值后验：每个粒子来自一次 leave-one-run-out 分布重构
        [tau_particles, info_particles, otsu_particles, safe_particles] = ...
            buildThresholdPosterior(baseline_runs, test_runs, j); %#ok<ASGLU>

        threshold_particles_by_case{i_case, j} = tau_particles;
        info_particles_by_case{i_case, j} = info_particles;

        all_cases_threshold_mean(i_case, j) = mean(tau_particles);
        all_cases_threshold_low(i_case, j)  = prctile(tau_particles, 2.5);
        all_cases_threshold_high(i_case, j) = prctile(tau_particles, 97.5);
        all_cases_info_strength(i_case, j)  = mean(info_particles);

        %% ROC 只用于展示分布可分性，不参与阈值设定
        combined_labels = [zeros(size(sub_base)); ones(size(sub_test))];
        combined_scores = [1.0 - sub_base; 1.0 - sub_test];
        if numel(unique(combined_labels)) == 2 && numel(unique(combined_scores)) > 1
            [FPR, TPR, ~, auc_val] = perfcurve(combined_labels, combined_scores, 1);
        else
            FPR = [0; 1]; TPR = [0; 1]; auc_val = NaN;
        end
        all_cases_AUC(i_case, j) = auc_val;

        %% PoD 阈值后验积分：不是 mean(alpha < 单点阈值)
        for idx = 1:n_runs
            run_samples = test_runs{idx}(:, j);
            PoD_data_adapt(idx, j) = posteriorIntegratedPoD(run_samples, tau_particles);
        end

        if j == 1 || j == n_dof
            builtin('plot', FPR, TPR, 'Color', roc_colors(i_case, :), 'LineWidth', 1.5);
        end
    end

    all_cases_mean_adapt(i_case, :) = mean(PoD_data_adapt, 1);
    all_cases_CI_lower(i_case, :)   = prctile(PoD_data_adapt, 2.5, 1);
    all_cases_CI_upper(i_case, :)   = prctile(PoD_data_adapt, 97.5, 1);

    grid on; box on;
    set(gca, 'XLim', [0, 1], 'YLim', [0, 1]);
    title(case_names{i_case}, 'FontSize', 10, 'FontWeight', 'bold');
    xlabel('FPR'); ylabel('TPR');

    text(0.18, 0.22, ...
        sprintf('E[T] = %.3f\nE[I] = %.3f\nPoD = 阈值后验积分', ...
        mean(all_cases_threshold_mean(i_case, :)), ...
        mean(all_cases_info_strength(i_case, :))), ...
        'FontWeight', 'bold', 'FontSize', 9);
end

exportgraphics(fig_roc, ...
    fullfile('figures', 'Fig4_Multi_Cases_ROC_Diagnostic_DistributionAdaptive.png'), ...
    'Resolution', 600);

%% =========================================================================
%% 🎨 四工况 PoD 概率地图
%% =========================================================================
fig_matrix = builtin('figure', 'Color', 'w', 'Position', [150, 150, 1120, 790]);
healthy_ref = cases_true{1};

for i_case = 1:n_cases
    subplot(2, 2, i_case);

    m_adapt = all_cases_mean_adapt(i_case, :);
    c_low   = all_cases_CI_lower(i_case, :);
    c_upp   = all_cases_CI_upper(i_case, :);

    c_low_plot = max(c_low, 0.0);
    c_upp_plot = min(c_upp, 1.0);

    err_L = m_adapt - c_low_plot;
    err_U = c_upp_plot - m_adapt;

    hBar = bar(1:n_dof, m_adapt, 'FaceColor', 'flat', 'EdgeColor', 'k', 'LineWidth', 1.1);
    alpha_true = cases_true{i_case};

    for k = 1:n_dof
        % 颜色只显示设计真值拓扑，不参与算法阈值和 PoD 计算
        if alpha_true(k) < healthy_ref(k)
            hBar.CData(k, :) = [0.85 0.15 0.15];
        else
            hBar.CData(k, :) = [0.15 0.45 0.75];
        end
    end

    hold on;
    errorbar(1:n_dof, m_adapt, err_L, err_U, 'k.', 'LineWidth', 1.3, 'CapSize', 8);

    grid on; box on;
    set(gca, 'YLim', [0, 1.15]);
    tick_labels = arrayfun(@(kk) sprintf('K%d', kk), 1:n_dof, 'UniformOutput', false);
    set(gca, 'XTick', 1:n_dof, 'XTickLabel', tick_labels, 'FontSize', 10);

    title(sprintf('%s | E[T] = %.3f | E[I] = %.3f', ...
        case_names{i_case}, ...
        mean(all_cases_threshold_mean(i_case, :)), ...
        mean(all_cases_info_strength(i_case, :))), ...
        'FontSize', 10.5, 'FontWeight', 'bold');

    ylabel('损伤定位概率 PoD, 95% CI', 'FontSize', 10);

    for ii = 1:n_dof
        text(ii, min(c_upp_plot(ii) + 0.04, 1.10), sprintf('%.3f', m_adapt(ii)), ...
            'HorizontalAlignment', 'center', 'FontWeight', 'bold', 'FontSize', 9);
    end
end

exportgraphics(fig_matrix, ...
    fullfile('figures', 'Fig3_All_Cases_PoD_Matrix_DistributionAdaptive.png'), ...
    'Resolution', 600);

%% =========================================================================
%% 🎨 阈值后验与信息强度图
%% =========================================================================
fig_tau = builtin('figure', 'Color', 'w', 'Position', [200, 120, 1150, 780]);
for i_case = 1:n_cases
    subplot(2, 2, i_case);
    tau_cell = threshold_particles_by_case(i_case, :);
    box_data = nan(n_runs, n_dof);
    for j = 1:n_dof
        tp = tau_cell{j};
        box_data(1:numel(tp), j) = tp(:);
    end
    tick_labels = arrayfun(@(kk) sprintf('K%d', kk), 1:n_dof, 'UniformOutput', false);
    boxplot(box_data, 'Labels', tick_labels);
    grid on; box on;
    ylabel('阈值后验粒子 T');
    title(sprintf('%s：阈值后验分布', case_names{i_case}), 'FontWeight', 'bold');
end
exportgraphics(fig_tau, fullfile('figures', 'Fig5_Threshold_Posterior_Distribution.png'), 'Resolution', 600);

%% =========================================================================
%% 💾 保存诊断结果，不删除 data_cache，便于复现实验与断点续跑
%% =========================================================================
save(fullfile('figures', 'adaptive_distribution_threshold_results.mat'), ...
    'all_cases_mean_adapt', 'all_cases_CI_lower', 'all_cases_CI_upper', ...
    'all_cases_AUC', 'all_cases_threshold_mean', 'all_cases_threshold_low', ...
    'all_cases_threshold_high', 'all_cases_info_strength', ...
    'threshold_particles_by_case', 'info_particles_by_case', ...
    'cases_true', 'case_names', 'n_runs', 'seeds_pool');

runtime_all_cases = toc(total_tic);

fprintf('\n========================================================================\n');
fprintf(' 🚀 分布内生阈值后验自适应诊断完成！总耗时: %.2f 秒。\n', runtime_all_cases);
fprintf('========================================================================\n');

for i_case = 1:n_cases
    fprintf(' 📌 【%s】\n', case_names{i_case});
    for j = 1:n_dof
        fprintf(['      K%d -> PoD: %.3f | 95%% CI: [%.3f, %.3f] | ', ...
                 'E[T]: %.3f | T-CI: [%.3f, %.3f] | 信息强度: %.3f | AUC: %.3f\n'], ...
            j, ...
            all_cases_mean_adapt(i_case, j), ...
            all_cases_CI_lower(i_case, j), ...
            all_cases_CI_upper(i_case, j), ...
            all_cases_threshold_mean(i_case, j), ...
            all_cases_threshold_low(i_case, j), ...
            all_cases_threshold_high(i_case, j), ...
            all_cases_info_strength(i_case, j), ...
            all_cases_AUC(i_case, j));
    end
    fprintf('------------------------------------------------------------------------\n');
end

%% ========================================================================
%% 🛠️ 局部函数区
%% ========================================================================
function pod = posteriorIntegratedPoD(samples, tau_particles)
    samples = samples(:);
    samples = samples(isfinite(samples));
    tau_particles = tau_particles(:);
    tau_particles = tau_particles(isfinite(tau_particles));

    if isempty(samples) || isempty(tau_particles)
        pod = NaN;
        return;
    end

    pod_given_tau = zeros(numel(tau_particles), 1);
    for q = 1:numel(tau_particles)
        pod_given_tau(q) = mean(samples < tau_particles(q));
    end
    pod = mean(pod_given_tau);
end

function [tau_particles, info_particles, otsu_particles, safe_particles] = ...
    buildThresholdPosterior(baseline_runs, test_runs, channel_id)

    n_particles = numel(test_runs);
    tau_particles  = zeros(n_particles, 1);
    info_particles = zeros(n_particles, 1);
    otsu_particles = zeros(n_particles, 1);
    safe_particles = zeros(n_particles, 1);

    for r = 1:n_particles
        train_id = setdiff(1:n_particles, r);
        if isempty(train_id)
            train_id = 1:n_particles;
        end

        base_train = collectChannelSamples(baseline_runs(train_id), channel_id);
        test_train = collectChannelSamples(test_runs(train_id), channel_id);

        [tau_particles(r), info_particles(r), otsu_particles(r), safe_particles(r)] = ...
            adaptiveThresholdParticle(base_train, test_train);
    end
end

function x = collectChannelSamples(run_cells, channel_id)
    x = [];
    for ii = 1:numel(run_cells)
        A = run_cells{ii};
        if isempty(A), continue; end
        if size(A, 2) < channel_id
            error('样本矩阵列数不足，无法读取第 %d 个支座通道。', channel_id);
        end
        x = [x; A(:, channel_id)]; %#ok<AGROW>
    end
    x = x(:);
    x = x(isfinite(x));
    if isempty(x)
        error('当前通道没有可用的有限样本。');
    end
end

function [tau, info_strength, t_otsu, t_safe] = adaptiveThresholdParticle(base_samples, test_samples)
    base_samples = cleanVector(base_samples);
    test_samples = cleanVector(test_samples);

    if isempty(base_samples) || isempty(test_samples)
        error('adaptiveThresholdParticle 输入样本为空。');
    end

    %% 安全底线：健康基准经验下支撑边界。
    %% 对 alpha < T 的损伤判据，T <= min(base_samples) 对训练健康样本为零经验误报。
    t_safe = min(base_samples);

    %% Otsu 候选：在健康基准 + 当前测试分布的混合经验谱上求最大类间能量。
    mixture_samples = [base_samples; test_samples];
    [t_otsu, otsu_energy] = computeEmpiricalOtsuThreshold(mixture_samples);

    %% 纯分布证据：方向优势、JS 散度、熵坍塌、Otsu 能量。
    direction_strength = computeDirectionalDamageStrength(base_samples, test_samples);
    [js_divergence, entropy_collapse] = computeDistributionEvidence(base_samples, test_samples);

    info_strength = direction_strength * ...
        (1 - (1 - js_divergence) * (1 - entropy_collapse) * (1 - otsu_energy));
    info_strength = clamp01(info_strength);

    %% 阈值后验粒子：强证据信任 Otsu；弱证据退守健康安全底线。
    tau = (1 - info_strength) * t_safe + info_strength * t_otsu;

    data_min = min(mixture_samples);
    data_max = max(mixture_samples);
    tau = min(max(tau, data_min), data_max);
end

function [t_otsu, eta] = computeEmpiricalOtsuThreshold(samples)
    x = cleanVector(samples);
    x = sort(x);
    n = numel(x);

    if n < 2 || all(x == x(1))
        t_otsu = median(x);
        eta = 0;
        return;
    end

    prefix_sum = cumsum(x);
    total_sum  = prefix_sum(end);
    idx = (1:n-1)';

    valid_split = x(1:end-1) < x(2:end);

    w0 = idx / n;
    w1 = 1 - w0;
    mu0 = prefix_sum(1:end-1) ./ idx;
    mu1 = (total_sum - prefix_sum(1:end-1)) ./ (n - idx);

    between_var = w0 .* w1 .* (mu0 - mu1).^2;
    between_var(~valid_split) = -inf;

    [max_between, best_idx] = max(between_var);
    if ~isfinite(max_between)
        t_otsu = median(x);
        eta = 0;
        return;
    end

    t_otsu = 0.5 * (x(best_idx) + x(best_idx + 1));

    total_var = mean((x - mean(x)).^2);
    if total_var <= eps
        eta = 0;
    else
        eta = clamp01(max_between / total_var);
    end
end

function direction_strength = computeDirectionalDamageStrength(base_samples, test_samples)
    base_samples = cleanVector(base_samples);
    test_samples = cleanVector(test_samples);

    nB = numel(base_samples);
    nT = numel(test_samples);
    if nB == 0 || nT == 0
        direction_strength = 0;
        return;
    end

    pooled = [base_samples; test_samples];
    ranks = tiedRankLocal(pooled);
    rank_test_sum = sum(ranks(nB+1:end));

    U_test_greater = rank_test_sum - nT * (nT + 1) / 2;
    p_test_greater_than_base = U_test_greater / (nB * nT);
    p_test_lower_than_base = 1 - p_test_greater_than_base;

    direction_strength = clamp01(2 * p_test_lower_than_base - 1);
end

function [js_divergence, entropy_collapse] = computeDistributionEvidence(base_samples, test_samples)
    base_samples = cleanVector(base_samples);
    test_samples = cleanVector(test_samples);
    pooled = [base_samples; test_samples];

    if numel(unique(pooled)) < 2
        js_divergence = 0;
        entropy_collapse = 0;
        return;
    end

    try
        [~, edges] = histcounts(pooled, 'BinMethod', 'fd');
    catch
        edges = linspace(min(pooled), max(pooled), max(2, ceil(sqrt(numel(pooled)))));
    end

    if numel(edges) < 2 || edges(1) == edges(end)
        js_divergence = 0;
        entropy_collapse = 0;
        return;
    end

    count_base = histcounts(base_samples, edges, 'Normalization', 'count');
    count_test = histcounts(test_samples, edges, 'Normalization', 'count');

    if sum(count_base) == 0 || sum(count_test) == 0
        js_divergence = 0;
        entropy_collapse = 0;
        return;
    end

    p0 = count_base / sum(count_base);
    q0 = count_test / sum(count_test);

    p = p0 + eps;
    q = q0 + eps;
    p = p / sum(p);
    q = q / sum(q);
    m = 0.5 * (p + q);

    KL_pm = sum(p .* log(p ./ m));
    KL_qm = sum(q .* log(q ./ m));

    js_divergence = clamp01(0.5 * (KL_pm + KL_qm) / log(2));

    H_base = normalizedEntropy01(p0);
    H_test = normalizedEntropy01(q0);

    if H_base <= eps
        entropy_collapse = 0;
    else
        entropy_collapse = clamp01((H_base - H_test) / H_base);
    end
end

function r = tiedRankLocal(x)
    x = x(:);
    [xs, order] = sort(x);
    n = numel(x);
    r_sorted = zeros(n, 1);
    i = 1;
    while i <= n
        j = i;
        while j < n && xs(j+1) == xs(i)
            j = j + 1;
        end
        r_sorted(i:j) = (i + j) / 2;
        i = j + 1;
    end
    r = zeros(n, 1);
    r(order) = r_sorted;
end

function H = normalizedEntropy01(prob_vec)
    p = prob_vec(:);
    p = p(p > 0);
    if numel(p) <= 1
        H = 0;
        return;
    end
    H = -sum(p .* log(p)) / log(numel(prob_vec));
    H = clamp01(H);
end

function x = cleanVector(x)
    x = x(:);
    x = x(isfinite(x));
end

function y = clamp01(x)
    y = min(max(x, 0), 1);
end

function post_samples = loadPostSamplesAuto(candidate_files)
    if ischar(candidate_files) || isstring(candidate_files)
        candidate_files = {char(candidate_files)};
    end

    priority_names = { ...
        'post_samples', 'posterior_samples', 'PosteriorSamples', ...
        'samples', 'Samples', 'chain', 'mcmc_samples', 'MCMC_samples' ...
    };

    for f = 1:numel(candidate_files)
        filename = candidate_files{f};
        if ~exist(filename, 'file')
            continue;
        end

        S = load(filename);

        for k = 1:numel(priority_names)
            name = priority_names{k};
            if isfield(S, name)
                A = tryConvertToNumericMatrix(S.(name));
                if isValidPosteriorMatrix(A)
                    post_samples = preparePosteriorMatrix(A);
                    return;
                end
            end
        end

        fields = fieldnames(S);
        for k = 1:numel(fields)
            A = tryConvertToNumericMatrix(S.(fields{k}));
            if isValidPosteriorMatrix(A)
                post_samples = preparePosteriorMatrix(A);
                return;
            end
        end
    end

    error(['没有找到可用的 MCMC 后验样本矩阵。请检查 bridge_bayesian_inversion 是否生成了：', newline, ...
           'figures/MCMC_final_table.mat 或 my_figures/MCMC_final_table.mat。']);
end

function A = tryConvertToNumericMatrix(v)
    A = [];

    if istable(v)
        try
            numeric_mask = varfun(@isnumeric, v, 'OutputFormat', 'uniform');
            A = table2array(v(:, numeric_mask));
        catch
            A = [];
        end
    elseif isnumeric(v)
        A = v;
    elseif isstruct(v)
        fields = fieldnames(v);
        for k = 1:numel(fields)
            A_try = tryConvertToNumericMatrix(v.(fields{k}));
            if isValidPosteriorMatrix(A_try)
                A = A_try;
                return;
            end
        end
    end

    if isempty(A)
        return;
    end

    A = double(A);
    if ndims(A) > 2
        A = reshape(A, size(A, 1), []);
    end

    if size(A, 1) == 4 && size(A, 2) > 4
        A = A';
    elseif size(A, 2) < 4 && size(A, 1) >= 4
        A = A';
    end
end

function tf = isValidPosteriorMatrix(A)
    tf = isnumeric(A) && ismatrix(A) && size(A, 1) > 1 && size(A, 2) >= 4;
end

function A = preparePosteriorMatrix(A)
    A = double(A);
    if ndims(A) > 2
        A = reshape(A, size(A, 1), []);
    end
    if size(A, 1) == 4 && size(A, 2) > 4
        A = A';
    end
    if size(A, 2) < 4 && size(A, 1) >= 4
        A = A';
    end
    if size(A, 2) < 4
        error('后验样本矩阵列数不足，至少需要 4 个支座通道。');
    end
    A = A(:, 1:4);
    finite_rows = all(isfinite(A), 2);
    A = A(finite_rows, :);
    if isempty(A)
        error('后验样本矩阵存在，但清洗有限值后为空。');
    end
end
