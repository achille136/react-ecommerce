  /*
    # ABC E-commerce Database Schema

    ## Overview
    Complete e-commerce database schema for ABC company including products, 
    categories, users, shopping carts, orders, and product reviews.

    ## New Tables

    ### 1. `categories`
    - `id` (uuid, primary key) - Unique category identifier
    - `name` (text) - Category name
    - `slug` (text, unique) - URL-friendly category identifier
    - `description` (text) - Category description
    - `created_at` (timestamptz) - Record creation timestamp

    ### 2. `products`
    - `id` (uuid, primary key) - Unique product identifier
    - `name` (text) - Product name
    - `slug` (text, unique) - URL-friendly product identifier
    - `description` (text) - Detailed product description
    - `price` (numeric) - Product price
    - `image_url` (text) - Product image URL
    - `category_id` (uuid, foreign key) - Reference to categories table
    - `stock_quantity` (integer) - Available inventory
    - `created_at` (timestamptz) - Record creation timestamp

    ### 3. `profiles`
    - `id` (uuid, primary key, references auth.users) - User identifier
    - `full_name` (text) - User's full name
    - `email` (text) - User's email address
    - `phone` (text) - User's phone number
    - `address` (text) - User's shipping address
    - `created_at` (timestamptz) - Record creation timestamp
    - `updated_at` (timestamptz) - Last update timestamp

    ### 4. `cart_items`
    - `id` (uuid, primary key) - Unique cart item identifier
    - `user_id` (uuid, foreign key) - Reference to auth.users
    - `product_id` (uuid, foreign key) - Reference to products table
    - `quantity` (integer) - Number of items
    - `created_at` (timestamptz) - Record creation timestamp
    - `updated_at` (timestamptz) - Last update timestamp

    ### 5. `orders`
    - `id` (uuid, primary key) - Unique order identifier
    - `user_id` (uuid, foreign key) - Reference to auth.users
    - `total_amount` (numeric) - Total order value
    - `status` (text) - Order status (pending, processing, shipped, delivered, cancelled)
    - `shipping_address` (text) - Delivery address
    - `created_at` (timestamptz) - Order creation timestamp

    ### 6. `order_items`
    - `id` (uuid, primary key) - Unique order item identifier
    - `order_id` (uuid, foreign key) - Reference to orders table
    - `product_id` (uuid, foreign key) - Reference to products table
    - `quantity` (integer) - Number of items ordered
    - `price` (numeric) - Price at time of purchase
    - `created_at` (timestamptz) - Record creation timestamp

    ### 7. `reviews`
    - `id` (uuid, primary key) - Unique review identifier
    - `product_id` (uuid, foreign key) - Reference to products table
    - `user_id` (uuid, foreign key) - Reference to auth.users
    - `rating` (integer) - Rating from 1-5
    - `comment` (text) - Review text
    - `created_at` (timestamptz) - Review creation timestamp

    ## Security
    - Enable Row Level Security (RLS) on all tables
    - Public read access for products, categories, and reviews
    - Authenticated users can manage their own cart items, orders, and profiles
    - Users can only create reviews for products they haven't reviewed yet
    
    ## Sample Data
    - Includes sample categories and products for testing
  */

  -- Create categories table
  CREATE TABLE IF NOT EXISTS categories (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    name text NOT NULL,
    slug text UNIQUE NOT NULL,
    description text,
    created_at timestamptz DEFAULT now()
  );

  -- Create products table
  CREATE TABLE IF NOT EXISTS products (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    name text NOT NULL,
    slug text UNIQUE NOT NULL,
    description text,
    price numeric(10, 2) NOT NULL CHECK (price >= 0),
    image_url text,
    category_id uuid REFERENCES categories(id) ON DELETE SET NULL,
    stock_quantity integer DEFAULT 0 CHECK (stock_quantity >= 0),
    created_at timestamptz DEFAULT now()
  );

  -- Create profiles table
  CREATE TABLE IF NOT EXISTS profiles (
    id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    full_name text,
    email text,
    phone text,
    address text,
    created_at timestamptz DEFAULT now(),
    updated_at timestamptz DEFAULT now()
  );

  -- Create cart_items table
  CREATE TABLE IF NOT EXISTS cart_items (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    product_id uuid NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    quantity integer NOT NULL DEFAULT 1 CHECK (quantity > 0),
    created_at timestamptz DEFAULT now(),
    updated_at timestamptz DEFAULT now(),
    UNIQUE(user_id, product_id)
  );

  -- Create orders table
  CREATE TABLE IF NOT EXISTS orders (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    total_amount numeric(10, 2) NOT NULL CHECK (total_amount >= 0),
    status text DEFAULT 'pending' CHECK (status IN ('pending', 'processing', 'shipped', 'delivered', 'cancelled')),
    shipping_address text NOT NULL,
    created_at timestamptz DEFAULT now()
  );

  -- Create order_items table
  CREATE TABLE IF NOT EXISTS order_items (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    order_id uuid NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    product_id uuid NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    quantity integer NOT NULL CHECK (quantity > 0),
    price numeric(10, 2) NOT NULL CHECK (price >= 0),
    created_at timestamptz DEFAULT now()
  );

  -- Create reviews table
  CREATE TABLE IF NOT EXISTS reviews (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    product_id uuid NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    rating integer NOT NULL CHECK (rating >= 1 AND rating <= 5),
    comment text,
    created_at timestamptz DEFAULT now(),
    UNIQUE(product_id, user_id)
  );

  -- Enable RLS
  ALTER TABLE categories ENABLE ROW LEVEL SECURITY;
  ALTER TABLE products ENABLE ROW LEVEL SECURITY;
  ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
  ALTER TABLE cart_items ENABLE ROW LEVEL SECURITY;
  ALTER TABLE orders ENABLE ROW LEVEL SECURITY;
  ALTER TABLE order_items ENABLE ROW LEVEL SECURITY;
  ALTER TABLE reviews ENABLE ROW LEVEL SECURITY;

  -- Categories policies (public read)
  CREATE POLICY "Anyone can view categories"
    ON categories FOR SELECT
    USING (true);

  -- Products policies (public read)
  CREATE POLICY "Anyone can view products"
    ON products FOR SELECT
    USING (true);

  -- Profiles policies
  CREATE POLICY "Users can view own profile"
    ON profiles FOR SELECT
    TO authenticated
    USING (auth.uid() = id);

  CREATE POLICY "Users can insert own profile"
    ON profiles FOR INSERT
    TO authenticated
    WITH CHECK (auth.uid() = id);

  CREATE POLICY "Users can update own profile"
    ON profiles FOR UPDATE
    TO authenticated
    USING (auth.uid() = id)
    WITH CHECK (auth.uid() = id);

  -- Cart items policies
  CREATE POLICY "Users can view own cart items"
    ON cart_items FOR SELECT
    TO authenticated
    USING (auth.uid() = user_id);

  CREATE POLICY "Users can insert own cart items"
    ON cart_items FOR INSERT
    TO authenticated
    WITH CHECK (auth.uid() = user_id);

  CREATE POLICY "Users can update own cart items"
    ON cart_items FOR UPDATE
    TO authenticated
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

  CREATE POLICY "Users can delete own cart items"
    ON cart_items FOR DELETE
    TO authenticated
    USING (auth.uid() = user_id);

  -- Orders policies
  CREATE POLICY "Users can view own orders"
    ON orders FOR SELECT
    TO authenticated
    USING (auth.uid() = user_id);
    

  CREATE POLICY "Users can insert own orders"
    ON orders FOR INSERT
    TO authenticated
    WITH CHECK (auth.uid() = user_id);

  -- Order items policies
  CREATE POLICY "Users can view own order items"
    ON order_items FOR SELECT
    TO authenticated
    USING (
      EXISTS (
        SELECT 1 FROM orders
        WHERE orders.id = order_items.order_id
        AND orders.user_id = auth.uid()
      )
    );

  -- Reviews policies
  CREATE POLICY "Anyone can view reviews"
    ON reviews FOR SELECT
    USING (true);

  CREATE POLICY "Authenticated users can create reviews"
    ON reviews FOR INSERT
    TO authenticated
    WITH CHECK (auth.uid() = user_id);

  CREATE POLICY "Users can update own reviews"
    ON reviews FOR UPDATE
    TO authenticated
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

  CREATE POLICY "Users can delete own reviews"
    ON reviews FOR DELETE
    TO authenticated
    USING (auth.uid() = user_id);

  -- Insert sample categories
  INSERT INTO categories (name, slug, description) VALUES
    ('Electronics', 'electronics', 'Latest electronic devices and gadgets'),
    ('Clothing', 'clothing', 'Fashion and apparel for all'),
    ('Home & Garden', 'home-garden', 'Everything for your home and garden'),
    ('Books', 'books', 'Wide selection of books across genres'),
    ('Sports', 'sports', 'Sports equipment and outdoor gear')
  ON CONFLICT (slug) DO NOTHING;

  -- Insert sample products
  INSERT INTO products (name, slug, description, price, image_url, category_id, stock_quantity) VALUES
    (
      'Wireless Headphones',
      'wireless-headphones',
      'High-quality wireless headphones with noise cancellation and 30-hour battery life',
      129.99,
      'https://images.pexels.com/photos/3394650/pexels-photo-3394650.jpeg?auto=compress&cs=tinysrgb&w=800',
      (SELECT id FROM categories WHERE slug = 'electronics'),
      50
    ),
    (
      'Smart Watch',
      'smart-watch',
      'Feature-packed smartwatch with fitness tracking, heart rate monitor, and GPS',
      249.99,
      'https://images.pexels.com/photos/437037/pexels-photo-437037.jpeg?auto=compress&cs=tinysrgb&w=800',
      (SELECT id FROM categories WHERE slug = 'electronics'),
      30
    ),
    (
      'Cotton T-Shirt',
      'cotton-t-shirt',
      'Comfortable 100% cotton t-shirt available in multiple colors',
      24.99,
      'https://images.pexels.com/photos/1040945/pexels-photo-1040945.jpeg?auto=compress&cs=tinysrgb&w=800',
      (SELECT id FROM categories WHERE slug = 'clothing'),
      100
    ),
    (
      'Denim Jeans',
      'denim-jeans',
      'Classic denim jeans with modern fit and premium quality fabric',
      59.99,
      'https://images.pexels.com/photos/1895943/pexels-photo-1895943.jpeg?auto=compress&cs=tinysrgb&w=800',
      (SELECT id FROM categories WHERE slug = 'clothing'),
      75
    ),
    (
      'Garden Tool Set',
      'garden-tool-set',
      'Complete 10-piece garden tool set with ergonomic handles',
      79.99,
      'https://images.pexels.com/photos/4505448/pexels-photo-4505448.jpeg?auto=compress&cs=tinysrgb&w=800',
      (SELECT id FROM categories WHERE slug = 'home-garden'),
      40
    ),
    (
      'LED Table Lamp',
      'led-table-lamp',
      'Modern LED table lamp with adjustable brightness and USB charging port',
      39.99,
      'https://images.pexels.com/photos/1112598/pexels-photo-1112598.jpeg?auto=compress&cs=tinysrgb&w=800',
      (SELECT id FROM categories WHERE slug = 'home-garden'),
      60
    ),
    (
      'Business Strategy Book',
      'business-strategy-book',
      'Comprehensive guide to modern business strategy and management',
      34.99,
      'https://images.pexels.com/photos/4963437/pexels-photo-4963437.jpeg?auto=compress&cs=tinysrgb&w=800',
      (SELECT id FROM categories WHERE slug = 'books'),
      80
    ),
    (
      'Yoga Mat',
      'yoga-mat',
      'Premium non-slip yoga mat with extra cushioning for comfort',
      44.99,
      'https://images.pexels.com/photos/4056535/pexels-photo-4056535.jpeg?auto=compress&cs=tinysrgb&w=800',
      (SELECT id FROM categories WHERE slug = 'sports'),
      45
    )
  ON CONFLICT (slug) DO NOTHING;

  -- Create indexes for better performance
  CREATE INDEX IF NOT EXISTS idx_products_category ON products(category_id);
  CREATE INDEX IF NOT EXISTS idx_products_slug ON products(slug);
  CREATE INDEX IF NOT EXISTS idx_cart_items_user ON cart_items(user_id);
  CREATE INDEX IF NOT EXISTS idx_orders_user ON orders(user_id);
  CREATE INDEX IF NOT EXISTS idx_reviews_product ON reviews(product_id);