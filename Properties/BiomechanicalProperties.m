function [Young, Shear, Poisson] = BiomechanicalProperties(tracks)

    laser_area = LaserArea();                           % Calculate the laser area
    [x_ref, y_ref] = DimensionScaler('demo.png');       % Calculate reference dimension
    
    Young = zeros(2, length(tracks));
    Poisson = zeros(2, length(tracks));
    Shear = zeros(2, length(tracks));
    
    for i = 1:length(tracks)
        track = tracks(i);
    
        % if isinf(track.speed)
        %     continue;
        % elseif isempty(track.speed)
        %     continue;
        % end
        
        x_diam = double(track.diameterX / x_ref);       % Normalize the X diameter by the reference dimension
        y_diam = double(track.diameterY / y_ref);       % Normalize the Y diameter by some reference value (y_ref is not defined in the provided code)

        y_0 = double(y_diam(1)) / 2;                    % Get the initial Y radius
        x_0 = double(x_diam(1)) / 2;                    % Get the initial X radius
    
        %% Area
        % Cell area (A_cell)
        temp = max(y_diam);
        y_max = double(temp(1)) / 2;                    % Find the maximum Y diameter and divide it by 2 to get the radius
        i_y_max = track.maxChangeIdY;                   % Get the index of the maximum change in Y diameter
        x_max = double(x_diam(i_y_max)) / 2;            % Get the X diameter at the index of the maximum change in Y diameter and divide it by 2 to get the radius
        cell_area = double(pi * y_max * x_max);         % Calculate the cell area using the radii
        
        % Final area (A)
        area = double(cell_area - laser_area);          % Subtract the laser area from the cell area to get the final area
    
        %% Force
        viscosity = double(1);                          % Set the viscosity value (1 in this case)
        radius = double((y_0 + x_0) / 2);               % Calculate the average radius using the radii
        
        % Velocity
        velocity = double(2.5 / 3600);                  % Convert the velocity from μl/hr to m^3/s
        force = double(6*pi*viscosity*radius*velocity); % Calculate the force using the formula
    
        %% Change in radius
        delta_y = y_max - y_0;                          % Calculate the change in y radius
        delta_x = x_max - x_0;                          % Calculate the change in x radius
    
        %% Young's Modulus
        numer = double(force / area);
        denom = double(delta_y / y_0);
    
        % if denom <= 0 || numer <= 0
        %     continue
        % end
        
        E = double(numer / denom);                      % Calculate Young's modulus
    
        Young(:, i) = [track.id; E];                    % Store the track ID and Young's modulus in the Young matrix
    
        %% Poisson's Ratio
        v_ratio_num = delta_x / x_0;                    % Calculate the numerator for Poisson's ratio
        v_ratio_den = delta_y / y_0;                    % Calculate the denominator for Poisson's ratio
        
        v = - v_ratio_num / v_ratio_den;                % Calculate Poisson's ratio
    
        Poisson(:, i) = [track.id; v];                  % Store the track ID and Poisson's ratio in the Poisson matrix
    
        %% Shear Modulus
        G = E / (2 * (1+v));                            % Calculate the shear modulus using Young's modulus and Poisson's ratio
    
        Shear(:, i) = [track.id; G];                    % Store the track ID and shear modulus in the Shear matrix
    
    end
    
    Young = Young(:, any(Young))';                      % Remove any columns in Young matrix that have all zeros and transpose the matrix
    Poisson = Poisson(:, any(Poisson))';                % Remove any columns in Poisson matrix that have all zeros and transpose the matrix
    Shear = Shear(:, any(Shear))';                      % Remove any columns in Shear matrix that have all zeros and transpose the matrix
end