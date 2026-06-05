function norm_data = normalize(data)
%% ========================================================================
%% ⚙️ [MODULE: UTILS] 数据归一化特征缩放工具 (0到1区间)
%% ========================================================================
    min_val = min(data(:)); 
    max_val = max(data(:));
    % 加入 1e-9 防止分母为 0 的数值崩溃
    norm_data = (data - min_val) ./ (max_val - min_val + 1e-9);
end