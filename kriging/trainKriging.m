%% ========================================================================
%% 📂 [MODULE: SURROGATE] trainKriging.m 
%% 高维动力响应面克里金（Kriging）训练主程序（6阶自适应全自动并网版）
%% 战略目标：自动锚定高阶频率，彻底粉碎一平线伪拟合，打通非线性动力映射！
%% ========================================================================
clear; clc; close all;

fprintf('========================================================================\n');
fprintf(' ⚙️  [数学地基重构] 正在调用高斯过程回归（Kriging）并行构建高维动力响应面...\n');
fprintf('========================================================================\n');

%% 📌 1. 读取 6 阶全新满血物理数据库
database_path = 'data/kriging_inversion_database.mat';
if ~exist(database_path, 'file')
    error('❌ [地基崩塌] 未找到 6 阶底层数据库，请先运行 generate_dataset！');
end
db_vars = load(database_path);

X_train = db_vars.dataset_X;        % 刚度输入矩阵 [40 x 4]
Y_train = db_vars.dataset_Y_freq;   % 🌟【核心自适应】：自动锁定为 6 阶 [40 x 6]

n_samples = size(X_train, 1);
n_vars = size(X_train, 2);
n_modes = size(Y_train, 2);         % 🌟 全自动识别为 6

fprintf(' 📊 成功并网高维数据流 -> 样本数: %d | 自变量(支座): %d | 因变量(固有频率): %d 阶\n', ...
        n_samples, n_vars, n_modes);

% =========================================================================
% 🌟【数据物理清洗】：强行剥离数值计算中可能产生的微幅虚部，确保输入 100% 为实数矩阵
% =========================================================================
X_train_clean = real(X_train); 
Y_train_clean = real(Y_train); 

%% 📌 2. 独享空间开辟与超参数优化训练
gp_models = cell(1, n_modes);          % 严格使用 cell 容器，不与标量/结构体混淆
Y_pred_cv = zeros(n_samples, n_modes); % 预留交叉验证画布

fprintf('\n 🧠 [数学拟合中] 正在调用高斯过程引擎独立训练 1 至 %d 阶超表面...\n', n_modes);
fprintf('------------------------------------------------------------------------\n');

for m = 1:n_modes
    % 降维安全调用官方标准回归引擎，全面使用 clean 后的实数矩阵
    gp_models{m} = fitrgp(X_train_clean, Y_train_clean(:, m), ...
        'KernelFunction', 'squaredexponential', ...
        'Standardize', true, ...
        'PredictMethod', 'exact');
    
    % 执行严格的留五法（5-Fold）交叉验证，确保散点图绝无水分
    cv_model = crossval(gp_models{m}, 'KFold', 5); 
    Y_pred_cv(:, m) = kfoldPredict(cv_model);
    
    % 计算当前阶数的学术回归指标 R^2（使用清洗后的真实物理频率）
    y_actual = Y_train_clean(:, m);
    y_pred = Y_pred_cv(:, m);
    SS_res = sum((y_actual - y_pred).^2);
    SS_tot = sum((y_actual - mean(y_actual)).^2);
    R2 = 1 - (SS_res / SS_tot);
    
    fprintf(' 🔒 [阶次 %d] 原厂高斯空间模型固化成功！留五法交叉验证置信度 R² = %.4f\n', m, R2);
end

%% 📌 3. 永久级前向前演代理模型打包封装
if ~exist('models', 'dir'), mkdir('models'); end
save('models/kriging_surrogate_models.mat', 'gp_models', 'n_modes', 'n_vars');
fprintf(' 💾 【第二战役完胜】原厂高精度高维大脑已顺利锁入硬盘模型箱！\n');

%% 📌 4. 自动化生成 6 阶学术对角回归散点图
builtin('figure', 'Color', 'w', 'Position', [150, 150, 950, 550]);
for m = 1:n_modes
    subplot(2, 3, m); % 🌟【核心修正】：动态调整布局为 2行3列，完美容纳 6 阶图面
    
    y_actual = Y_train_clean(:, m);
    y_pred = Y_pred_cv(:, m);
    
    % 绘制 45° 完美黄金回归斜线
    min_val = min([y_actual; y_pred]) * 0.98;
    max_val = max([y_actual; y_pred]) * 1.02;
    builtin('plot', [min_val, max_val], [min_val, max_val], 'r--', 'LineWidth', 1.5); hold on;
    
    % 绘制真实物理响应点
    builtin('plot', y_actual, y_pred, 'bo', 'MarkerSize', 5, 'MarkerFaceColor', 'b');
    
    grid on; box on;
    xlim([min_val, max_val]); ylim([min_val, max_val]);
    xlabel('有限元真实频率 (Hz)', 'FontSize', 9); ylabel('Kriging 预测频率 (Hz)', 'FontSize', 9);
    title(sprintf('第 %d 阶内置 GP 回归散点图', m), 'FontSize', 10, 'FontWeight', 'bold');
end

% 导出高清晰度响应面插图
if ~exist('figures', 'dir'), mkdir('figures'); end
exportgraphics(gcf, 'figures/Fig3_Kriging_Regression_Best.png', 'Resolution', 600);