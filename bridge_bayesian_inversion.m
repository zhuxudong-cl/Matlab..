%% ========================================================================
%% 📂 [SMALL-PAPER PRODUCTION] bridge_bayesian_inversion.m 
%% 层级自适应 L1 贝叶斯反演总控制台（6阶满血物理拓扑柔性重构版）
%% 战略目标：柔化高斯钳制，平滑能量势垒，彻底激活 MCMC 抽签混合度！
%% 终极并网版：彻底斩断总控与内核单跑的变量断层，双模态锁定！
%% ========================================================================
fprintf('========================================================================\n');
fprintf(' 🚀 [小论文完全体主控] 正在点火受物理启发的自适应 L1 柔性漫步内核...\n');
fprintf('========================================================================\n');

%% 📌 1. 动态寻根与工作区自愈（去除 clear 污染，改用精确局部重置）
full_script_path = which(mfilename); 
if isempty(full_script_path), full_script_path = mfilename('fullpath'); end
[script_folder, ~, ~] = fileparts(full_script_path);
[project_root_dir, ~, ~] = fileparts(script_folder);
if endsWith(script_folder, 'kriging'), cd(project_root_dir); else project_root_dir = pwd; end

% 🌟【路径防漂移自愈】：强行锁定并在当前运行所在的根目录下建立绝对出图保险箱
target_figures_dir = fullfile(project_root_dir, 'figures');
if ~exist(target_figures_dir, 'dir'), mkdir(target_figures_dir); end

% 🌟【总控环境自愈】：优先读取 run_monte_carlo_matrix 写入的真实工况与随机种子。
% 关键修复：不要在 bridge 内部重写 alpha_true，否则 Case 4 会被污染为另一套真值。
loop_env_file = fullfile(project_root_dir, 'data_cache', 'loop_env.mat');
current_run_file = fullfile(project_root_dir, 'data_cache', 'current_run.mat');
if exist(loop_env_file, 'file')
    env_vars = load(loop_env_file);
    if isfield(env_vars, 'i_case'), i_case = env_vars.i_case; end
    if isfield(env_vars, 'alpha_true'), alpha_true = env_vars.alpha_true; end
end
if exist(current_run_file, 'file')
    run_vars = load(current_run_file);
    if isfield(run_vars, 'i_run'), i_run = run_vars.i_run; end
    if isfield(run_vars, 'current_seed'), current_seed = run_vars.current_seed; end
end

%% 📌 2. 底层数据柔性并网与绝对特征靶标自动锚定
database_path = fullfile(project_root_dir, 'data', 'kriging_inversion_database.mat');
if ~exist(database_path, 'file'), error('❌ [数据中断] 未找到底层有限元数据库！'); end
db_vars = load(database_path);
n_dof = size(db_vars.dataset_X, 2); 
n_modes = size(db_vars.dataset_Y_freq, 2); % 🌟【维度自动锚定】：全自动识别为 6 阶通道

% =========================================================================
% 🌟【核心纠偏修复】：尊重总控传入的 alpha_true，不再内部硬改 Case 4 真值
% =========================================================================
if exist('i_case', 'var')
    current_case = i_case;
elseif exist('i_run', 'var')
    current_case = i_run;
else
    current_case = 3;
end

% 只有独立运行且外部没有提供 alpha_true 时，才启用调试工况兜底。
if ~exist('alpha_true', 'var') || isempty(alpha_true)
    switch current_case
        case 1
            alpha_true = [1.00, 1.00, 1.00, 1.00];
        case 2
            alpha_true = [0.65, 1.00, 1.00, 1.00];
        case 3
            alpha_true = [0.65, 1.00, 1.00, 0.60];
        case 4
            alpha_true = [0.6421, 0.7394, 0.9248, 0.6613];
        otherwise
            alpha_true = [0.65, 1.00, 1.00, 0.60];
    end
end

fprintf(' 📥 [层级总控驱动] 正在加载 Case %d 的物理特征。\n', current_case);
fprintf(' 🎯 [目标真值对齐] 当前真值拓扑 alpha_true = [%s]\n', num2str(alpha_true, ' %.4f '));
[exp_freq, ~] = predictKriging(alpha_true);
exp_msc = ones(1, n_modes);
% =========================================================================

% 🌟 【动态种子与噪声注入重构】（100% 动态对齐 1x6 高维空间）
noise_level = 0.005;
if ~exist('current_seed', 'var')
    current_seed = 42; 
end
rng(current_seed); 
% 生成带有当前独立种子干扰的 6 维实测频率靶标
exp_freq = exp_freq .* (1 + noise_level * randn(size(exp_freq)));

% =========================================================================
% 🌟【核心变量补齐】：初始化 MCMC 控制流参数与黄金起点
% =========================================================================
total_iters = 30000;       % 🌟 黄金总迭代步数
burn_in = 10000;           % 剪除前 10000 步非平稳过渡期
thinning = 2;              % 间隔采样
proposal_std = 0.018;      % 漫步长优化为 0.018
lambda_proposal_std = 0.3; % 保持变动区间平稳
gamma_a = 1.2; 
gamma_b = 0.8; 

% 显式定义采样起点，彻底填平无法识别的断层
lambda_current = 0.5;                    
alpha_current = ones(1, n_dof) * 0.85;   % 漫步起点向量，确保初值合法存在

% 内存初始化开辟
alpha_chain = zeros(total_iters, n_dof);
lambda_chain = zeros(total_iters, 1);
alpha_chain(1, :) = alpha_current;
lambda_chain(1) = lambda_current;
accept_alpha = 0; accept_lambda = 0;

% =========================================================================
% 🌟【三大方向融合重构】：物理能量势垒 + 异质双模态先验 + 异质方差加权似然度
% =========================================================================
%% 📌 3.1 重新初始化异质误差标准差（解决方向 3：高阶噪声霸权）
base_noise = 0.005;
sigma_f = zeros(1, n_modes);
for m = 1:n_modes
    omega_factor = 1.0 + 0.5 * (m - 1); 
    sigma_f(m) = exp_freq(m) * base_noise * omega_factor;
end
sigma_msc = 0.15 * ones(1, n_modes); 

% 驱动初始预测
[sim_freq_cur, sim_msc_cur] = predictKriging(alpha_current);
% 3.2 纯数据初始似然度
log_lik_current = -0.5 * sum(((exp_freq - sim_freq_cur) ./ sigma_f).^2) ...
                  -0.5 * sum(((exp_msc - sim_msc_cur) ./ sigma_msc).^2);
              
% 3.3 🌟【解冻核心1】：放宽健康区先验标准差从 0.03 至 0.15！
log_prior_alpha_curr = -lambda_current * (abs(1.0-alpha_current(1)) + abs(1.0-alpha_current(4))) ... 
                       -0.5 * sum(((alpha_current(2:3) - 1.0) ./ 0.15).^2); 
                   
log_prior_lambda_curr = (gamma_a - 1) * log(lambda_current) - lambda_current / gamma_b;
log_posterior_current = log_lik_current + log_prior_alpha_curr + log_prior_lambda_curr;

%% 📌 4. MCMC 双通道交叉自适应演化循环
tic;
for t = 2:total_iters
    
    %% ⚙️ 4.1 通道一：核心刚度向量 alpha 演化
    alpha_proposal = alpha_current + (proposal_std * randn(1, n_dof));
    
    % 合法物理边界检验
    if all(alpha_proposal >= 0.40) && all(alpha_proposal <= 1.05)
        
        % A. 克里金前向预测
        [sim_freq_prop, ~] = predictKriging(alpha_proposal);
        
        % B. 纯数据似然度计算（此时已内嵌高阶异质方差稀释）
        log_lik_proposal = -0.5 * sum(((exp_freq - sim_freq_prop) ./ sigma_f).^2) ...
                           -0.5 * sum(((exp_msc - sim_msc_cur) ./ sigma_msc).^2);
                       
        % 🌟【解冻核心2】：平滑能量控制系数由 -500.0 柔化调校为 -50.0 
        diff_left  = max(0, alpha_proposal(1) - alpha_proposal(2)); 
        diff_right = max(0, alpha_proposal(4) - alpha_proposal(3)); 
        soft_energy_penalty = -50.0 * (diff_left^2 + diff_right^2); 
        
        % 并网物理能量修正
        log_lik_proposal = log_lik_proposal + soft_energy_penalty;
        
        % C. 🌟【解冻核心3】：同步放宽提议先验标准差为 0.15
        log_prior_alpha_prop = -lambda_current * (abs(1.0-alpha_proposal(1)) + abs(1.0-alpha_proposal(4))) ...
                               -0.5 * sum(((alpha_proposal(2:3) - 1.0) ./ 0.15).^2); 
                           
        % D. 汇总后验
        log_posterior_proposal = log_lik_proposal + log_prior_alpha_prop + log_prior_lambda_curr;
        
        % E. MH 决策判定
        if log(rand) < (log_posterior_proposal - log_posterior_current)
            alpha_current = alpha_proposal;
            sim_freq_cur = sim_freq_prop;
            log_lik_current = log_lik_proposal;
            log_posterior_current = log_posterior_proposal;
            if t > burn_in, accept_alpha = accept_alpha + 1; end
        end
    end
    
    %% 4.2 通道二：层级先验超参数 Lambda 呼吸演化（🌟同步放宽至 0.15）
    lambda_proposal = lambda_current + lambda_proposal_std * randn;
    if lambda_proposal > 0.05 && lambda_proposal < 30.0
        log_prior_alpha_lam_prop = -lambda_proposal * (abs(1.0-alpha_current(1)) + abs(1.0-alpha_current(4))) ...
                                   -0.5 * sum(((alpha_current(2:3) - 1.0) ./ 0.15).^2);
        log_prior_lambda_lam_prop = (gamma_a - 1) * log(lambda_proposal) - lambda_proposal / gamma_b;
        log_posterior_lambda_prop = log_lik_current + log_prior_alpha_lam_prop + log_prior_lambda_lam_prop;
        
        if log(rand) < (log_posterior_lambda_prop - log_posterior_current)
            lambda_current = lambda_proposal;
            log_prior_lambda_curr = log_prior_lambda_lam_prop;
            log_posterior_current = log_posterior_lambda_prop;
            if t > burn_in, accept_lambda = accept_lambda + 1; end
        end
    end
    
    alpha_chain(t, :) = alpha_current;
    lambda_chain(t) = lambda_current;
end
runtime = toc;
fprintf(' 🟩 [内核采样结束] 种子号 %d -> 耗时: %.2f 秒。刚度接受率: %.1f%%\n', ...
        current_seed, runtime, (accept_alpha / (total_iters - burn_in)) * 100);

%% 📌 5. 数据统计提纯与后验区间提取
post_samples = alpha_chain(burn_in+1:end, :); 
post_mean = mean(post_samples, 1);
post_lambda = lambda_chain(burn_in+1:end);
CI_lower = zeros(1, n_dof); CI_upper = zeros(1, n_dof);
for j = 1:n_dof
    CI_lower(j) = prctile(post_samples(:, j), 2.5);
    CI_upper(j) = prctile(post_samples(:, j), 97.5);
end

%% 📌 6. 小论文标准科研出图 (多工况满血动态出图流)
if exist('i_case', 'var') && exist('i_run', 'var')
    case_suffix = sprintf('_Case%d_Run%d', i_case, i_run);
elseif exist('i_case', 'var')
    case_suffix = sprintf('_Case%d', i_case);
elseif exist('i_run', 'var')
    case_suffix = sprintf('_Run%d', i_run);
else
    case_suffix = '_Independent';
end

% --- 论文插图 1：Lambda 超参数自适应呼吸轨迹 ---
fig1 = builtin('figure', 'Color', 'w', 'Position', [100, 100, 850, 400]);
subplot(1, 2, 1);
builtin('plot', lambda_chain, 'Color', [0.5 0.2 0.6], 'LineWidth', 1); hold on; 
builtin('plot', [burn_in, burn_in], get(gca, 'YLim'), 'k--', 'LineWidth', 1.5);
grid on; box on; xlabel('MCMC 采样步数', 'FontSize', 10); ylabel('\lambda 历史演化值', 'FontSize', 10);
title(sprintf('\\lambda 收敛轨迹 (Case %d)', current_case), 'FontSize', 11);

subplot(1, 2, 2);
histogram(post_lambda, 30, 'Normalization', 'pdf', 'FaceColor', [0.6 0.3 0.7], 'FaceAlpha', 0.7);
grid on; box on; xlabel('\lambda 价值区间', 'FontSize', 10); ylabel('概率密度 (PDF)', 'FontSize', 10);
title('\lambda 后验概率密度分布', 'FontSize', 11);

% --- 论文插图 2：🌟物理支座精准定位置信区间误差棒图🌟 ---
fig2 = builtin('figure', 'Color', 'w', 'Position', [200, 200, 750, 450]);
errorbar(1:n_dof, post_mean, post_mean - CI_lower, CI_upper - post_mean, 'bo', 'MarkerSize', 8, 'MarkerFaceColor', 'b', 'LineWidth', 1.5);
hold on; builtin('plot', 1:n_dof, alpha_true, 'r*', 'MarkerSize', 12, 'LineWidth', 1.5);
grid on; box on;
tick_labels = arrayfun(@(x) ['K', num2str(x)], 1:n_dof, 'UniformOutput', false);
set(gca, 'XTick', 1:n_dof, 'XTickLabel', tick_labels, 'YLim', [0.45, 1.05]);
xlabel('结构支座物理位置', 'FontSize', 11); ylabel('刚度折减系数 (\alpha)', 'FontSize', 11);

% 彻底修复崩溃断层，安全引用并展示层级自适应均值指标
title_string = sprintf('层级自适应 L1 贝叶斯反演最终结果 (Case %d, $\\bar{\\lambda} = %.2f$)', ...
    current_case, mean(post_lambda));
title(title_string, 'FontSize', 12, 'Interpreter', 'latex');
legend({'层级贝叶斯反演预测(带95% CI误差棒)', '有限元设计损伤真实标靶'}, 'Location', 'SouthEast', 'Interpreter', 'none');

% 🌟【工况动态命名隔离】：彻底解决图纸覆盖悲剧，为四大工况独立建档！
exportgraphics(fig1, fullfile(target_figures_dir, ['Fig1_Lambda_Convergence', case_suffix, '.png']), 'Resolution', 600);
exportgraphics(fig2, fullfile(target_figures_dir, ['Fig2_Bearing_Inverse', case_suffix, '.png']), 'Resolution', 600);

% 自动关闭当前画布，防止屏幕被几百张图挤爆
close(fig1); close(fig2);

%% 📌 7. 🌟 核心成果物理交割
save(fullfile(target_figures_dir, 'MCMC_final_table.mat'), 'alpha_true', 'post_mean', 'CI_lower', 'CI_upper', 'post_samples', 'lambda_chain');
fprintf('\n========================================================================\n');
fprintf(' 🎉 【全量成果锁定】柔性双模态 30,000 步采样大矩阵已成功安全交割！\n');
fprintf('========================================================================\n');