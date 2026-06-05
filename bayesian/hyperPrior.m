function log_hp = hyperPrior(lambda)
%% ========================================================================
%% ⚙️ [MODULE: BAYESIAN] 共轭 Gamma 超先验 (Hyper-prior) 概率函数
%% ========================================================================
    % 设定 Gamma 分布的形状(shape)和尺度(rate)参数
    shape_param = 2.0; 
    rate_param  = 0.1;
    log_hp = (shape_param - 1) * log(lambda) - rate_param * lambda;
end