function [chain, lambda_history, ar_history] = adaptive_mcmc(N_iter, dim, real_freq, real_MSC, initial_lambda, proposal_std)
%% ========================================================================
%% ⚙️ [MODULE: MCMC] 自适应 MCMC 空间漫步总装主循环 
%% 作用：严格调度所有子模块，执行万次高维降噪反演
%% ========================================================================
    % 预分配物理内存墙
    chain = zeros(N_iter, dim);
    lambda_history = zeros(N_iter, 1);
    ar_history = zeros(N_iter, 1); % 记录动态接受率
    accept_count = 0;
    
    % 锚定合理的探索起点 (全桥名义健康 0.95)
    current_alpha = ones(1, dim) * 0.95; 
    current_lambda = initial_lambda;
    
    % 获取起点的初始能级 (跨文件夹调用贝叶斯后验大闸)
    current_log_post = logPosterior(current_alpha, real_freq, real_MSC, current_lambda);
    
    % 调度 Jaya 初始化基因
    [X_best, X_worst] = jaya_init(); 

    fprintf('🚀 [MCMC] 正在启动 15,000 步高维空间漫步...\n');
    
    for t = 1:N_iter
        % 1. 调度 Proposal 算子：Jaya 有向探索
        proposed_alpha = proposal(current_alpha, X_best, X_worst, proposal_std);
        
        % 2. 调度自适应 lambda 更新 (跨文件夹调用贝叶斯算子)
        current_lambda = adaptive_lambda(initial_lambda, X_best, current_alpha); 
        lambda_history(t) = current_lambda;
        
        % 3. 调度后验大闸：计算新坐标的贝叶斯能级
        proposed_log_post = logPosterior(proposed_alpha, real_freq, real_MSC, current_lambda);
        
        % 4. 调度 Metropolis 裁判：判定生死
        if metropolis(current_log_post, proposed_log_post)
            current_alpha = proposed_alpha;
            current_log_post = proposed_log_post;
            accept_count = accept_count + 1;
        end
        
        % 存档与收敛统计
        chain(t, :) = current_alpha;
        ar_history(t) = (accept_count / t) * 100; % 动态接受率追踪
        
        % 每 3000 步执行一次进度播报与收敛探测
        if mod(t, 3000) == 0
            is_conv = convergence_check(chain(max(1, t-1000):t, :));
            status = '探索中'; if is_conv, status = '已平稳'; end
            fprintf('  - Iter: %5d/%d | 接受率: %5.2f%% | 状态: [%s]\n', t, N_iter, ar_history(t), status);
        end
    end
    fprintf('🟩 [MCMC] 空间漫步大循环圆满结束！\n\n');
end