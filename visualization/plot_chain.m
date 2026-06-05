function plot_chain(chain, burn_in)
%% ========================================================================
%% ⚙️ [MODULE: VISUALIZATION] 绘制 MCMC 迭代迹线图 (对应 PPT 图5.1左侧)
%% ========================================================================
    figure('Color', 'w', 'Name', '参数空间迭代迹线');
    % 提取 2# 支座的迭代历程
    plot(1:size(chain,1), chain(:, 2), 'Color', [0.15, 0.42, 0.69], 'LineWidth', 0.8); 
    hold on; grid on;
    xline(burn_in, 'r--', 'LineWidth', 2.0, 'Label', '平稳段收敛边界');
    yline(0.72, 'k-', 'LineWidth', 1.5, 'Label', '真实物理靶心 (0.72)');
    
    xlabel('马尔可夫链迭代步数 Steps', 'FontWeight', 'bold'); 
    ylabel('2# 支座刚度参数 \alpha_2', 'FontWeight', 'bold'); 
    title('融合 Jaya 基因的 MCMC 趋利避害空间探索迹线', 'FontSize', 12);
    set(gca, 'TickDir', 'in', 'LineWidth', 1.0);
end