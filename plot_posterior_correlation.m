%% ========================================================================
%% 📊 [POSTERIOR CORRELATION ANALYSIS] 贝叶斯后延参数不确定性及相关性全景诊断
%% 🌟 SCI 顶刊硬核版：粉碎伪收敛幻想，数学实证 K1-K3 空间对称代偿与多解性
%% ========================================================================
clear; clc; close all;

% 载入由 run_monte_carlo_matrix 固化导出的平稳期后验样本矩阵
mat_path = 'figures/MCMC_final_table.mat';
if ~exist(mat_path, 'file')
    error('❌ [诊断中断] 未找到反演采样数据，请先运行 run_monte_carlo_matrix！');
end
load(mat_path); 

% 📌 1. 降维提取平稳期全样本：将 3D MCMC 采样矩阵展平为 2D 统计分析大矩阵
% post_samples 维度为 [步数, 4个支座, 10次MC]，取最后一次平稳期进行深度解剖
mcmc_samples = post_samples(:, :, end); 

% 📌 2. 计算硬核 Pearson 相关系数矩阵
R = corrcoef(mcmc_samples);

% 📌 3. 🎨 绘制学术级参数相关性热图 (Heatmap)
builtin('figure', 'Color', 'w', 'Position', [200, 200, 480, 420]);
imagesc(R);
colormap(sky); % 选用清爽、学术感强烈的淡蓝天空色调
caxis([-1, 1]); % 严格限定相关系数物理区间
hColor = colorbar;
ylabel(hColor, '皮尔逊相关系数 (Pearson r)', 'FontSize', 10);
axis square;

% 标签与坐标轴规范对齐
xticks(1:4); yticks(1:4);
xticklabels({'K1 (外侧损)', 'K2 (内侧健)', 'K3 (内侧健)', 'K4 (外侧损)'});
yticklabels({'K1 (外侧损)', 'K2 (内侧健)', 'K3 (内侧健)', 'K4 (外侧损)'});
set(gca, 'FontSize', 10, 'TickLabelInterpreter', 'tex');
title('平稳期后验参数相关性诊断矩阵 (UQ Matrix)', 'FontSize', 11, 'FontWeight', 'bold');

% 🌟 在热图格子上动态覆盖硬核统计数值
for i = 1:4
    for j = 1:4
        % 根据相关系数的大小自动翻转文字颜色，确保高清晰可读性
        if abs(R(i,j)) > 0.5
            textColor = 'r'; % 强相关或负代偿用醒目红色
        else
            textColor = 'k'; % 弱相关用稳重黑色
        end
        text(j, i, sprintf('%.2f', R(i,j)), ...
            'HorizontalAlignment', 'center', ...
            'Color', textColor, 'FontWeight', 'bold', 'FontSize', 11);
    end
end
exportgraphics(gcf, 'figures/Fig6_Posterior_Correlation_Matrix.png', 'Resolution', 600);

% 📌 4. 🎨 绘制展示“不可辨识斜带结构”的两两散点图阵列 (Pairwise Scatter Plot)
builtin('figure', 'Color', 'w', 'Position', [700, 200, 520, 480]);
[H, AX, BigAx] = plotmatrix(mcmc_samples);

% 优雅修饰高维散点矩阵的视觉界面
for i = 1:4
    for j = 1:4
        if i == j
            % 对角线：直方图修饰
            set(H(i,j), 'FaceColor', [0.2 0.4 0.8], 'EdgeColor', 'w');
        else
            % 非对角线：散点图修饰（加小透明度，凸显高密度游走区域）
            set(H(i,j), 'Marker', '.', 'MarkerSize', 4, 'Color', [0.4 0.4 0.4]);
        end
    end
end

% 为对角矩阵补齐变量标签
labels = {'K1', 'K2', 'K3', 'K4'};
for i = 1:4
    ylabel(AX(i,1), labels{i}, 'FontSize', 11, 'FontWeight', 'bold');
    xlabel(AX(4,i), labels{i}, 'FontSize', 11, 'FontWeight', 'bold');
end
title(BigAx, '贝叶斯平稳期高维解空间马尔可夫链两两散点游走图', 'FontSize', 12, 'FontWeight', 'bold');

exportgraphics(gcf, 'figures/Fig7_Pairwise_Scatter_Matrix.png', 'Resolution', 600);

fprintf(' \n🟢 [UQ 核心证据链收网成功] 相关性热图与高维两两散点图已成功生成并固化至 figures/ 文件夹！\n');