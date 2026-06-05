function [log_lik, log_lik_freq, log_lik_MSC] = logLikelihood(sim_freq, real_freq, sim_MSC, real_MSC)
%% ========================================================================
%% ⚙️ [MODULE: BAYESIAN] 冲击动力学多维条件对数似然评估大闸
%% ========================================================================
    % 1. 频率标量似然 (容忍 2% 的名义波动误差)
    sigma_f = 0.02 * real_freq; 
    log_lik_freq = -0.5 * sum( (sim_freq - real_freq).^2 ./ (sigma_f.^2) );

    % 2. 变化率矢量似然 (核心：极致收紧至 1%，强行阻断完好区代偿下塌)
    sigma_MSC = 0.01 * abs(real_MSC) + 1e-5; % 加 1e-5 防零分母崩溃
    log_lik_MSC = -0.5 * sum(sum( (sim_MSC - real_MSC).^2 ./ (sigma_MSC.^2) ));
    
    % 条件似然总汇流
    log_lik = log_lik_freq + log_lik_MSC;
end
