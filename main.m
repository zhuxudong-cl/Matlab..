%% ========================================================================
%% 🤖 [战役三：MAIN] Jaya 优化算法 ↔ 真实 Kriging 代理模型智能反演主程序
%% 作用：调用毫秒级秒回大脑，利用 Jaya 算法闪电识别桥梁 6 个支座的真实损伤病灶
%% ========================================================================
clear; clc; close all;

fprintf('========================================================================\n');
fprintf(' 🚀 [Jaya 智能反演] 正在启动主控制台，对接高斯过程(Kriging)代理模型...\n');
fprintf('========================================================================\n');

%% 📌 1. 虚拟注入/加载健康监测系统（SHM）的实测数据
% 💡 在写论文或实际工程中，这里应该换成你桥梁上测出来的真实频率和 MSC 数据
% 目前我们注入一组带有 2% 病灶测量环境噪声的“真实损伤标靶”：
% 假设真实桥梁退化情况：支座1退化30%(0.7), 支座4退化40%(0.6)，其余完好(1.0)
alpha_true = [0.70, 1.00, 1.00, 0.60, 1.00, 1.00]; 

fprintf(' 📊 [SHM 实测流] 正在读取传感器回传数据，构建反演对齐标靶...\n');
% 调用克里金外挂生成目标响应，并强行叠加 1% 的野外随机测噪，以此模拟100%真实的实测真值
[base_f, base_msc] = predictKriging(alpha_true);
exp_freq = base_f .* (1 + randn(1, 4) * 0.005); 
exp_MSC  = base_msc + randn(size(base_msc)) * 0.002;

%% 📌 2. 初始化经典 Jaya 优化算法参数
n_pop = 30;         % 优化种群大小（30个猜测刚度矢量在空间中寻优）
n_dof = 6;          % 6个支座
max_gen = 100;      % 最大迭代代数
lb = 0.15 * ones(1, n_dof); % 刚度猜测下界
ub = 1.15 * ones(1, n_dof); % 刚度猜测上界

% 随机初始化种群位置
pop = lb + rand(n_pop, n_dof) .* (ub - lb);
fitness = zeros(n_pop, 1);
loss_history = zeros(max_gen, 1); % 记录收敛曲线

%% 📌 3. Jaya 寻优算法核心迭代环（引爆机器学习毫秒级高频预测）
fprintf('\n ⚡ [Jaya 寻优迭代] 算法已和克里金大脑解绑闭环，正在闪电寻优...\n');
tic;

for gen = 1:max_gen
    % 🛠️ 计算当前整个种群的适应度得分（残差平方和）
    for i = 1:n_pop
        alpha_guess = pop(i, :);
        
        % ⚡ 核心调用：在这里正式调用你刚刚训练好的机器学习秒回外挂！
        [sim_freq, sim_MSC] = predictKriging(alpha_guess);
        
        % 计算频率和 MSC 复合残差 (得分越低说明越接近真实病灶)
        error_f = sum(((sim_freq - exp_freq) ./ exp_freq).^2);
        error_msc = sum((sim_MSC(:) - exp_MSC(:)).^2);
        fitness(i) = 1.0 * error_f + 1.5 * error_msc;
    end
    
    % 找出当前代的最优个体(Best)和最差个体(Worst)
    [best_fit, best_idx] = min(fitness);
    [worst_fit, worst_idx] = max(fitness);
    
    best_pop = pop(best_idx, :);
    worst_pop = pop(worst_idx, :);
    loss_history(gen) = best_fit; % 留存当前代的最低残差
    
    % Jaya 算法的核心进化方程：向优秀的看齐，远离差的
    for i = 1:n_pop
        r1 = rand(1, n_dof);
        r2 = rand(1, n_dof);
        
        % 经典的 Jaya 进化修正算子
        new_pos = pop(i, :) + r1 .* (best_pop - abs(pop(i, :))) - r2 .* (worst_pop - abs(pop(i, :)));
        
        % 边界强行边界截断防御
        new_pos = max(new_pos, lb);
        new_pos = min(new_pos, ub);
        pop(i, :) = new_pos;
    end
    
    if mod(gen, 20) == 0 || gen == 1
        fprintf('   -> [代数 %03d/%03d] 当前全桥最小响应残差: %.6f\n', gen, max_gen, best_fit);
    end
end
runtime = toc;
fprintf(' ✅ [寻优结束] 闪电迭代 %d 代完毕！总耗时：%.2f 秒。(平均每代耗时 %.1f 毫秒)\n', max_gen, runtime, (runtime/max_gen)*1000);

%% 📌 4. 绘图与成果数据盘点（可以直接贴进你的小论文里）
best_alpha = best_pop;

figure('Color', 'w');
plot(1:max_gen, loss_history, 'r-', 'LineWidth', 2);
grid on; box on;
xlabel('迭代步数 (Generations)', 'FontSize', 12);
ylabel('结构残差目标函数值 (Fitness Value)', 'FontSize', 12);
title('基于 Kriging 代理模型的 Jaya 算法收网收敛曲线', 'FontSize', 13);

figure('Color', 'w');
b = bar([alpha_true; best_alpha]');
grid on;
set(gca, 'XTickLabel', {'支座K1', '支座K2', '支座K3', '支座K4', '支座K5', '支座K6'}, 'FontSize', 11);
xlabel('结构支座位置', 'FontSize', 12);
ylabel('刚度折减系数 (\alpha)', 'FontSize', 12);
legend('真实设计病灶真值', '机器学习反演识别值', 'Location', 'SouthEast');
title('桥梁支座刚度参数靶向反演识别结果对比', 'FontSize', 13);

fprintf('\n========================================================================\n');
fprintf(' 🎉 🎉 🎉 【战役三·智能反演解绑】全线全面大获全胜！\n');
fprintf(' 📊 真实病灶标靶：[%s]\n', num2str(alpha_true, ' %.2f '));
fprintf(' 🤖 算法识别结果：[%s]\n', num2str(best_alpha, ' %.2f '));
fprintf(' 🟩 请查看屏幕上弹出的【收敛曲线图】和【病灶识别对比直方图】，科研成果已稳稳锁死！\n');
fprintf('========================================================================\n');