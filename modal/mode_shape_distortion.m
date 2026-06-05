function distortion_values = mode_shape_distortion(Phi_sim, Phi_real, damage_node)
%% ========================================================================
%% ⚙️ [MODULE: MODAL] 冲击振型局部微观畸变能级 (Delta Phi) 计算器
%% 作用：剥离出损伤节点处的空间特异性突跳，支撑图 4.8 的靶向标注
%% ========================================================================
    num_modes = size(Phi_sim, 1);
    distortion_values = zeros(1, num_modes);
    
    for m = 1:num_modes
        y_sim_dmg  = Phi_sim(m, damage_node);
        y_real_dmg = Phi_real(m, damage_node);
        
        % 计算理论与实测在病灶点处的位移残差突跳值
        distortion_values(m) = y_real_dmg - y_sim_dmg;
    end
end