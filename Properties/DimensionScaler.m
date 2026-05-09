function [x_ref, y_ref] = DimensionScaler(filename)
    A = imread(filename);                               % Read the image specified by the filename
    
    grayImage = rgb2gray(A);                            % Convert the image to grayscale
    
    % Binarize the grayscale image
    threshold = 0.5;
    binaryImage = imbinarize(grayImage, threshold);
    % binaryImage = im2bw(grayImage, threshold);
    
    % Find circles in the binary image with radii between 6 and 1000 pixels
    [centersDark, radiiDark] = imfindcircles(A, [6 1000], 'ObjectPolarity', 'bright');
    
    radiiDark = median(radiiDark);
    diamDark = radiiDark * 2;
    
    x_ref = diamDark / (6.8 * 10^-6);                   % Calculate the reference dimension for X by dividing the radius by a scaling factor
    y_ref = diamDark / (6.8 * 10^-6);                   % Calculate the reference dimension for Y by dividing the radius by a scaling factor
    
    figure;
    imshow(binaryImage);
    viscircles(centersDark, radiiDark, 'Color', 'b');   % Visualize the detected circles on the image
end