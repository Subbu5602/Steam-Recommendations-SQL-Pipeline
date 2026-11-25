DROP TABLE IF EXISTS recommendations CASCADE;
DROP TABLE IF EXISTS games CASCADE;
DROP TABLE IF EXISTS users CASCADE;

CREATE TABLE users (
    user_id INTEGER NOT NULL PRIMARY KEY,
    products INTEGER NOT NULL,
    reviews INTEGER NOT NULL
);

CREATE TABLE games (
    app_id INTEGER NOT NULL PRIMARY KEY,
    title VARCHAR(200) NOT NULL,
    date_release DATE NOT NULL,
    win BOOLEAN NOT NULL,
    mac BOOLEAN NOT NULL,
    linux BOOLEAN NOT NULL,
    rating VARCHAR(100) NOT NULL,
    positive_ratio INTEGER NOT NULL,
    user_reviews INTEGER NOT NULL,
    price_final DOUBLE PRECISION NOT NULL,
    price_original DOUBLE PRECISION NOT NULL,
    discount DOUBLE PRECISION NOT NULL,
    steam_deck BOOLEAN NOT NULL
);

CREATE TABLE recommendations (
    user_id INTEGER NOT NULL,
    app_id INTEGER NOT NULL,
    helpful INTEGER NOT NULL,
    funny INTEGER NOT NULL,
    date DATE NOT NULL,
    is_recommended BOOLEAN NOT NULL,
    hours DOUBLE PRECISION NOT NULL,
    review_id INTEGER NOT NULL PRIMARY KEY,
    CONSTRAINT fk_users FOREIGN KEY (user_id) REFERENCES users(user_id),
    CONSTRAINT fk_games FOREIGN KEY (app_id) REFERENCES games(app_id)
);

