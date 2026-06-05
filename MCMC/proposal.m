function proposed_alpha = proposal(current_alpha, X_best, X_worst, std_dev)
%% ========================================================================
%% ⚙️ [MODULE: MCMC] 融合 Jaya 趋利避害基因的有向 Proposals 试探算子
%% 作用：打破盲目随机游走，赋予马尔可夫链“高智能向导”
%% ========================================================================
    
    % 🎯 Jaya 核心引力场方程：
    % 试探方向 = 向最优靠拢 (0.12权重) + 逃离最差 (0.08权重)
    jaya_vector = 0.12 * (X_best - abs(current_alpha)) - 0.08 * (X_worst - abs(current_alpha));
    
    % 注入合理的局部随机布朗运动，保证高维空间的遍历性
    proposed_alpha = current_alpha + jaya_vector + randn(1, length(current_alpha)) * std_dev;
    
    % 强行物理边界截断防暴走 (刚度折减系数严禁跨越 0.15~1.15 区间)
    proposed_alpha = max(proposed_alpha, 0.15); 
    proposed_alpha = min(proposed_alpha, 1.15);
end

