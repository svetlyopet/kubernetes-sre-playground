CREATE TABLE IF NOT EXISTS products (
    id SERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    price DECIMAL(10, 2) NOT NULL
);

INSERT INTO products (name, price) VALUES
    ('Wireless Keyboard', 49.99),
    ('USB-C Hub', 34.50),
    ('Mechanical Mouse', 59.00),
    ('27-inch Monitor', 299.99),
    ('Noise-Cancelling Headphones', 189.00)
ON CONFLICT DO NOTHING;
