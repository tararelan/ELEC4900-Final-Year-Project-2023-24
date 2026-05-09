function area = LaserArea()
    A = imread('LaserSpot.jpg');                    % Read the image containing the laser spot
    
    [center, radii] = imfindcircles(A, [1 30]);     % Find circles in the image with radii between 1 and 30 pixels
    radii = radii(:);                               % Convert the radii to a column vector
    
    radius = min(radii);                            
    area = pi * (radius^2);                         % Calculate the area of the laser spot
    
    figure;
    imshow(A);
    hold on;
    viscircles(center, radius, 'Color', 'r');       % Visualize the circle on the image in red
    hold off;
end