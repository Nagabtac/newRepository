CREATE TABLE users (
    id SERIAL PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE posts (
    id SERIAL PRIMARY KEY,
    user_id INT NOT NULL,
    title VARCHAR(255) NOT NULL,
    body TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id)
);

CREATE TABLE comments (
    id SERIAL PRIMARY KEY,
    post_id INT NOT NULL,
    user_id INT NOT NULL,
    comment TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (post_id) REFERENCES posts(id),
    FOREIGN KEY (user_id) REFERENCES users(id)
);

INSERT INTO users (username) VALUES 
('Darwin'), 
('dan'), 
('Yoo'), 
('Melvin'), 
('Rheyven');

INSERT INTO posts (user_id, title, body) VALUES
(3, 'pro procastinator', 'Blerp'),
(4, 'Bike to Agoo', 'Nothing beats a jet 2 holiday!.'),
(5, 'Rides', 'Pagudpod'),
(1, 'weiiii', 'Rides Hype'),
(5, 'Bike', 'To luna');

INSERT INTO comments (post_id, user_id, comment) VALUES
(3, 1, 'sanaol, lalalal'),
(4, 5, 'Milk,cohffee'),
(5, 2, 'okkk'),
(1, 4, 'nice'),
(5, 3, 'umazing');
