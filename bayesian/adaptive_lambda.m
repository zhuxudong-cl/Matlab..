function current_lambda = adaptive_lambda(initial_lambda, X_best, current_alpha)
%% ========================================================================
%% ⚙️ [MODULE: BAYESIAN] 层级共轭超参数 (Lambda) 自适应呼吸更新算子
%% ========================================================================
    % 计算当前参数猜测与 Jaya 历史最优靶心之间的空间残差
    current_error = mean(abs(X_best - current_alpha));
    
    % 残差越小，证明越逼近健康基准，大剪刀拉力瞬间倍增，死锁虚警
    current_lambda = initial_lambda * (1.0 + 2.0 * (1.0 - current_error)); 
end