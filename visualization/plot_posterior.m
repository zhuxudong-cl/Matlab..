function plot_posterior(stable_chain)
%% ========================================================================
%% ⚙️ [MODULE: VISUALIZATION] 绘制后验概率密度钟形曲线 (对应 PPT 图5.1右侧)
%% ========================================================================
    figure('Color', 'w', 'Name', '平稳段后验密度PDF');
    % 绘制 2# 支座的后验 PDF
    histogram(stable_chain(:, 2), 40, 'Normalization', 'pdf', 'FaceColor', [0.20, 0.53, 0.37], 'EdgeColor', 'w');
    hold on; grid on;
    
    xlabel('刚度估计值 \alpha', 'FontWeight', 'bold'); 
    ylabel('后验概率密度 PDF', 'FontWeight', 'bold'); 
    title('靶向病灶点的高凝聚态饱满后验密度分布', 'FontSize', 12);
    set(gca, 'TickDir', 'in', 'LineWidth', 1.0);
end