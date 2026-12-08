function plot_flops_square
close all
clc

ARCH = "GB200";
PREC = "z";

if strcmp(PREC, "d")

    OP = [
        "GEMM", ARCH + "/", "oz2_results_" + PREC + "gemm_*", "$AB$";
        "SYRK", ARCH + "/", "oz2_results_" + PREC + "syrk_*", "$A^{T\!\!}A$";
        "SYR2K", ARCH + "/", "oz2_results_" + PREC + "syr2k_*", "$A^{T\!\!}B + B^{T\!\!}A$";
        "TRMM", ARCH + "/", "oz2_results_" + PREC + "trmm_*", "$UA$";
        "SYMM", ARCH + "/", "oz2_results_" + PREC + "symm_*", "$SA$";
        ];

else

    OP = [
        "GEMM", ARCH + "/", "oz2_results_" + PREC + "gemm_*", "$AB$";
        "HERK", ARCH + "/", "oz2_results_" + PREC + "herk_*", "$A^{H\!\!}A$";
        "HER2K", ARCH + "/", "oz2_results_" + PREC + "her2k_*", "$A^{H\!\!}B + B^{H\!\!}A$";
        "TRMM", ARCH + "/", "oz2_results_" + PREC + "trmm_*", "$UA$";
        "HEMM", ARCH + "/", "oz2_results_" + PREC + "hemm_*", "$HA$";
        ];

end

n_op = size(OP,1);
FigWidth   = 1100;
FigHeight  = 320;
FontSize   = 11;
FontName   = "Yu Gothic UI Semibold";

SIZE = [4096 8192 16384 32768];

if strcmp(PREC,"d")
    Oz2_i8 = "OS2-i8-fast-14";
    Oz2_f8 = "OS2-f8-fast-10";
else
    Oz2_i8 = "OS2-i8-fast-15";
    Oz2_f8 = "OS2-f8-fast-11";
    Oz2_i8_NAME = "GEMMul8 INT8";
    Oz2_f8_NAME = "GEMMul8 FP8";
end
cuBLAS_emu = "cublas_FP64emu-55";
cuBLAS_emu_NAME = "cuBLAS emulation";
native_NAME = "cuBLAS native FP64";

tflops = nan(n_op,4,length(SIZE));

op_idx = 0;
for op = OP'

    op

    op_idx = op_idx+1;
    CSV = dir(op(2) + op(3));
    CSV_name = op(2) + CSV.name;

    data = detectImportOptions(CSV_name);

    idx = find(strcmp(data.VariableNames,"n"));
    data.SelectedVariableNames = idx;
    N = readmatrix(CSV_name,data);

    idx = find(contains(data.VariableNames,"unction"));
    data.SelectedVariableNames = idx;
    FUNC = readmatrix(CSV_name,data);

    idx = find(contains(data.VariableNames,"TFLOPS"));
    data.SelectedVariableNames = idx;
    TFLOPS = readmatrix(CSV_name,data);

    for n = SIZE
        ni = find(n == SIZE);
        idx = (N == n) & strcmp(FUNC, upper(PREC) + op(1));
        if any(idx) && ~strcmp(op(1),"TRTRMM")
            tflops(op_idx, 1, ni) = TFLOPS(idx);
        end

        idx = (N == n) & strcmp(FUNC, cuBLAS_emu);
        if any(idx) && ~strcmp(op(1),"TRTRMM")
            tflops(op_idx, 2, ni) = TFLOPS(idx);
        end

        idx = (N == n) & strcmp(FUNC, Oz2_i8);
        if any(idx)
            tflops(op_idx, 3, ni) = TFLOPS(idx);
        end

        idx = (N == n) & strcmp(FUNC, Oz2_f8);
        if any(idx)
            tflops(op_idx, 4, ni) = TFLOPS(idx);
        end
    end
end

fig = figure('Position',[50,50,FigWidth,FigHeight]);
tile = tiledlayout(1,length(SIZE));
yl = [inf,-inf];
for i=1:length(SIZE)
    nexttile;
    hold on;

    SIZE(i)
    OP(:,1)'
    (tflops(:,3,i)./tflops(:,2,i))'
    b = bar(1:n_op, tflops(:,3,i), 0.85, 'FaceColor', "#8c7753");
    b3 = bar(1:n_op, tflops(:,4,i), 0.6, 'FaceColor', "#cbc2b4");
    b2 = bar(1:n_op, tflops(:,2,i), 0.3, 'FaceColor', "#faf7f0");
    bar(1:n_op, tflops(:,1,i), 0.1, 'FaceColor', "#A6725A");

    % if i==length(SIZE)
    % b(1).Labels = OP(:,4);
    % b(1).Interpreter = 'latex';
    %
    % xtips = b(1).XEndPoints;
    % ytips1 = b(1).YEndPoints;
    % ytips2 = b2(1).YEndPoints;
    % ytips = ytips1 * 9/10;
    % labels = "\times" + string(round(b(1).YData./b2(1).YData,1));
    % text(xtips,ytips,labels, ...
    %     'HorizontalAlignment','center',...
    %     'VerticalAlignment','top', ...
    %     'Color','w', ...
    %     'FontSize',FontSize, ...
    %     'FontName',FontName);
    % end

    ratio = round(b(1).YData./b2(1).YData,1);
    b(1).Labels = "\times " + string(ratio);
    b(1).Labels(ratio < 1) = "";
    b(1).Interpreter = 'latex';
    b(1).FontSize = 11;

    if any(ratio < 1)
        b2(1).Labels(ratio < 1) = "\times " + string(ratio(ratio < 1));
        b2(1).Labels(ratio >= 1) = " ";
        b2(1).Interpreter = 'latex';
        b2(1).FontSize = 11;
    end

    grid on;
    set(gca,'GridColor',"#8c7753",'GridAlpha',0.2)
    xlim([0.25,n_op+0.75]);
    xticks(1:n_op);
    xticklabels(OP(:,1));
    xtickangle(45)
    yticks(0:20:300);
    if strcmp(PREC,"z")
        yticks(0:40:500);
    end
    title("\itn = " + SIZE(i),'Interpreter','tex');
    set(gca,'FontSize',FontSize,'FontName',FontName);
    ylim('padded');
    yl_tmp = ylim;
    yl(1) = min(yl(1),yl_tmp(1));
    yl(2) = max(yl(2),yl_tmp(2)+10);
end
for i=1:length(SIZE)
    nexttile(i);
    ylim(yl);
    if i>1
        yticklabels("");
    end
    if i==length(SIZE)
        lgd = legend(Oz2_i8_NAME,Oz2_f8_NAME,cuBLAS_emu_NAME,native_NAME);
        lgd.Interpreter = 'tex';
        lgd.FontName = FontName;
        lgd.FontSize = FontSize;
        % lgd.Location = 'northeast';
        lgd.Layout.Tile = 'north';
        lgd.NumColumns = 4;
    end
    if i == length(SIZE)
        yyaxis right
        ylim(yl);
        yticks(0:20:300);
        if strcmp(PREC,"z")
            yticks(0:40:500);
        end
        ax = gca;
        ax.YAxis(2).Color = 'k';
        set(gca,'FontSize',FontSize,'FontName',FontName);
    end
end
ylabel(tile,'TFLOP/s','FontName',FontName);
% if strcmp(PREC,"z")
% title(lgd,'Complex','FontName',FontName);
% else
% title(lgd,'Real','FontName',FontName);
% end
tile.TileSpacing = "none";
tile.Padding = "compact";
set(gca,'FontSize',FontSize,'FontName',FontName);

exportgraphics(fig, ARCH + "_level3_"+lower(PREC)+".png",'Resolution',600);
savefig(fig, ARCH + "_level3_"+lower(PREC));

end

