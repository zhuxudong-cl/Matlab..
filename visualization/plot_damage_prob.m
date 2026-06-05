function plot_damage_prob(error_array)
%% ========================================================================
%% ⚙️ [MODULE: VISUALIZATION] 绘制虚警误差消融看板 (对应 PPT 50.2%->0% 磁贴)
%% ========================================================================
    figure('Color', 'w', 'Name', '虚警误差压制柱状图');
    b = bar(error_array, 0.6, 'FaceColor', [0.85, 0.22, 0.22]);
    hold on; grid on;
    
    xlabel('连续梁空间支撑节点编号', 'FontWeight', 'bold'); 
    ylabel('绝对虚警误差 (%)', 'FontWeight', 'bold'); 
    title('层级 L1 贝叶斯稀疏大剪刀虚警压制性能 (\approx 0% 锁死)', 'FontSize', 12);
    set(gca, 'XTick', 1:length(error_array), 'XTickLabel', {'1#', '2#(损伤)', '3#', '4#', '5#', '6#'});
    ylim([0, max(0.1, max(error_array)*1.2)]);
end