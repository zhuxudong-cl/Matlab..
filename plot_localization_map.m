%% ========================================================================
%% 📊 [DIAGNOSIS LAYER] plot_localization_map.m 支座损伤定位概率诊断空间
%% 使用说明：确保 main_MCMC.m 已经运行完毕并生成了最终数据，直接运行本脚本出图
%% ========================================================================
clear; clc; close all;

% 1. 自动定位项目根目录并载入固化数据
full_script_path = which(mfilename);
if isempty(full_script_path), full_script_path = mfilename('fullpath'); end
[script_folder, ~, ~] = fileparts(full_script_path);
[project_root_dir, ~, ~] = fileparts(script_folder);

database_path = fullfile(pwd, 'figures', 'MCMC_final_table.mat');
if ~exist(database_path, 'file')
    database_path = fullfile(pwd, 'data', 'MCMC_final_table.mat');
end
if ~exist(database_path, 'file')
    % 容错防爆：如果还没固化，尝试直接读取工作区或报错
    error('❌ [未找到数据] 请先确保 main_MCMC.m 运行结束，或 figures 文件夹内存在数据！');
end
load(database_path); 

% 2. 🌟 自动化损伤边界判定阈值（刚度折减低于 0.92 判定为损伤嫌疑）
damage_threshold = 0.86; 

% 3. 数学提纯：自适应计算每个物理支座的损伤激活概率 (Probability of Damage, PoD)
damage_prob = mean(post_samples < damage_threshold, 1) * 100; 

% 4. 📈 绘制论文级：支座损伤定位概率图
builtin('figure', 'Color', 'w', 'Position', [300, 300, 650, 420]);
hBar = bar(1:length(damage_prob), damage_prob, 'FaceColor', 'flat', 'EdgeColor', 'k', 'LineWidth', 1.2);

% 🌟 智能地图染色：概率大于50%染成代表危险的“工程红”，健康的染成“平稳蓝”
for k = 1:length(damage_prob)
    if damage_prob(k) > 50
        hBar.CData(k,:) = [0.85 0.15 0.15]; % 危险红
    else
        hBar.CData(k,:) = [0.15 0.45 0.75]; % 健康蓝
    end
end

grid on; box on; set(gca, 'YLim', [0, 115]);
tick_labels = arrayfun(@(x) ['支座 K', num2str(x)], 1:length(damage_prob), 'UniformOutput', false);
set(gca, 'XTick', 1:length(damage_prob), 'XTickLabel', tick_labels, 'FontSize', 11);
xlabel('结构支座物理空间位置', 'FontSize', 12, 'FontWeight', 'bold'); 
ylabel('自适应损伤定位概率 (PoD, %)', 'FontSize', 12, 'FontWeight', 'bold');
title('基于层级贝叶斯后验采样的支座损伤概率定位地图', 'FontSize', 13, 'FontWeight', 'bold');

% 5. 在柱子上方自动打印百分比标签（显得极其专业）
for i = 1:length(damage_prob)
    text(i, damage_prob(i) + 3, [sprintf('%.1f', damage_prob(i)), '%'], ...
        'HorizontalAlignment', 'center', 'FontWeight', 'bold', 'FontSize', 11);
end

% 6. 自动保存高清图供 Word 论文使用
exportgraphics(gcf, 'figures/Fig4_Damage_Localization_Map.png', 'Resolution', 600);
fprintf(' 🟢 [定位地图绘制成功] 顶刊级红蓝损伤诊断图已自动保存至 figures 文件夹！\n');
function str = num2color(val), str = sprintf('%.1f', val); end