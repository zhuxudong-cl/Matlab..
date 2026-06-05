function log_post = logPosterior(alpha, real_freq, real_MSC, lambda)
%% ========================================================================
%% ⚙️ [MODULE: BAYESIAN] 联合对数后验概率网闸总控 (后向决策器)
%% 作用：调度 Kriging 前向算力，并网多维似然，挂载稀疏惩罚，计算最终能级
%% ========================================================================
    % 1. 🚀 跨模块调用外挂：调度 Kriging 获取 0.001s 前向显式响应
    % (利用其自适应机制，若未传模型则触发基准超参数)
    [sim_freq, sim_MSC] = predictKriging(alpha);

    % 2. 调度内部似然大闸
    [log_lik, ~, ~] = logLikelihood(sim_freq, real_freq, sim_MSC, real_MSC);

    % 3. 调度内部空间剪刀
    log_prior = logPrior_L1(alpha, lambda);

    % 4. 调度超先验能级
    log_hp = hyperPrior(lambda);

    % 5. 概率流全局汇流合龙
    log_post = log_lik + log_prior + log_hp;
end