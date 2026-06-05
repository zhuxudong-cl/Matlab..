function [MAC_matrix, mean_mac_diag] = calc_MAC(Phi_sim, Phi_real)
%% ========================================================================
%% ⚙️ [MODULE: MODAL] 模态保证准则 (MAC) 矩阵运算器
%% 作用：计算高维空间振型相关性，支撑 0.99+ 保真度消融图纸
%% ========================================================================
    num_modes = size(Phi_sim, 1);
    MAC_matrix = zeros(num_modes, num_modes);
    
    for i = 1:num_modes
        phi_s = Phi_sim(i, :)'; 
        for j = 1:num_modes
            phi_r = Phi_real(j, :)'; 
            
            % 执行标准 MAC 数理方程
            numerator = (phi_s' * phi_r)^2;
            denominator = (phi_s' * phi_s) * (phi_r' * phi_r);
            MAC_matrix(i, j) = numerator / denominator;
        end
    end
    % 提取主对角线元素的平均值，作为全局保真度宏观指标
    mean_mac_diag = mean(diag(MAC_matrix));
end
