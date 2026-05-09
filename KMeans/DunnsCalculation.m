function DI = DunnsCalculation(number_of_clusters, distM, ind)
    i = number_of_clusters;
    interdis = [];
    intradis = [];

    % Finding minimum distance between clusters
    for i2 = 1:i
        indi = ind == i2;
        indj = ind ~= i2;
        temp = abs(distM(indi, indj));
        dxy = min(temp(:));
        interdis = [interdis; dxy];
    end
    dmin = min(interdis(:));

    % Finding maximum distance in a cluster
    for i2 = 1:i
        indi = find(ind == i2);
        temp = abs(distM(indi, indi));
        dx = max(temp(:));
        intradis = [intradis; dx];
    end
    dmax = max(intradis(:));

    DI = dmin / dmax;
end