function is_accepted = metropolis(log_post_current, log_post_proposed)
%% ========================================================================
%% ⚙️ [MODULE: MCMC] 标准 Metropolis-Hastings 接受准则 (Accept/Reject)
%% ========================================================================
    % 计算后验对数概率的爬升梯度
    log_r = log_post_proposed - log_post_current;
    
    % 抛硬币机制：大概率向高能级攀爬，小概率允许下坡以跳出局部极值
    is_accepted = log(rand()) < log_r;
end