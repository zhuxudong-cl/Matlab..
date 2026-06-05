function noisy_data = add_noise(clean_data, noise_level)
%% ========================================================================
%% ⚙️ [MODULE: UTILS] 高斯白噪声污染工具 (用于后续鲁棒性消融测试)
%% ========================================================================
    noise = noise_level * randn(size(clean_data)) .* abs(clean_data);
    noisy_data = clean_data + noise;
end