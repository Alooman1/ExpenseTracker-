-- Seed demo transactions for the first registered user.
-- Runs once via migration; safe to skip if no user exists yet.
DO $$
DECLARE
    uid UUID;
BEGIN
    SELECT id INTO uid FROM users ORDER BY created_at LIMIT 1;
    IF uid IS NULL THEN RETURN; END IF;

    -- Set monthly income for demo
    UPDATE users SET monthly_income = 75000 WHERE id = uid AND monthly_income IS NULL;

    INSERT INTO transactions (user_id, amount, merchant, category, payment_method, timestamp, source) VALUES
    -- June 2026
    (uid, 450, 'Swiggy', 'food', 'upi', '2026-06-22 13:30:00+05:30', 'manual'),
    (uid, 1200, 'Amazon', 'shopping', 'card', '2026-06-21 18:15:00+05:30', 'manual'),
    (uid, 80, 'Metro Recharge', 'transport', 'upi', '2026-06-21 08:45:00+05:30', 'manual'),
    (uid, 2500, 'Airtel Broadband', 'bills', 'upi', '2026-06-20 10:00:00+05:30', 'manual'),
    (uid, 350, 'Zomato', 'food', 'upi', '2026-06-19 20:30:00+05:30', 'manual'),
    (uid, 150, 'Uber', 'transport', 'upi', '2026-06-19 09:15:00+05:30', 'manual'),
    (uid, 3200, 'Reliance Fresh', 'groceries', 'card', '2026-06-18 17:00:00+05:30', 'manual'),
    (uid, 500, 'Netflix', 'entertainment', 'card', '2026-06-17 00:01:00+05:30', 'manual'),
    (uid, 200, 'Starbucks', 'food', 'upi', '2026-06-16 16:20:00+05:30', 'manual'),
    (uid, 850, 'Apollo Pharmacy', 'health', 'upi', '2026-06-15 11:30:00+05:30', 'manual'),
    (uid, 4500, 'Decathlon', 'shopping', 'card', '2026-06-14 14:45:00+05:30', 'manual'),
    (uid, 120, 'Ola', 'transport', 'upi', '2026-06-13 22:10:00+05:30', 'manual'),
    (uid, 1800, 'Dominos', 'food', 'upi', '2026-06-12 19:45:00+05:30', 'manual'),
    (uid, 600, 'Blinkit', 'groceries', 'upi', '2026-06-11 10:30:00+05:30', 'manual'),
    (uid, 950, 'BookMyShow', 'entertainment', 'upi', '2026-06-10 18:00:00+05:30', 'manual'),

    -- May 2026
    (uid, 15000, 'Rent Transfer', 'bills', 'netbanking', '2026-05-01 09:00:00+05:30', 'manual'),
    (uid, 2200, 'Electricity Bill', 'bills', 'upi', '2026-05-03 10:00:00+05:30', 'manual'),
    (uid, 380, 'Swiggy', 'food', 'upi', '2026-05-05 13:15:00+05:30', 'manual'),
    (uid, 6500, 'Flipkart', 'shopping', 'card', '2026-05-07 16:30:00+05:30', 'manual'),
    (uid, 250, 'Uber', 'transport', 'upi', '2026-05-08 08:30:00+05:30', 'manual'),
    (uid, 4200, 'BigBasket', 'groceries', 'upi', '2026-05-10 11:00:00+05:30', 'manual'),
    (uid, 1100, 'Zomato', 'food', 'upi', '2026-05-12 20:00:00+05:30', 'manual'),
    (uid, 299, 'Spotify', 'entertainment', 'card', '2026-05-13 00:01:00+05:30', 'manual'),
    (uid, 180, 'Rapido', 'transport', 'upi', '2026-05-14 07:45:00+05:30', 'manual'),
    (uid, 3500, 'Myntra', 'shopping', 'card', '2026-05-16 15:20:00+05:30', 'manual'),
    (uid, 750, 'Cafe Coffee Day', 'food', 'upi', '2026-05-18 17:00:00+05:30', 'manual'),
    (uid, 2800, 'Zepto', 'groceries', 'upi', '2026-05-20 09:30:00+05:30', 'manual'),
    (uid, 5000, 'Udemy', 'education', 'card', '2026-05-22 12:00:00+05:30', 'manual'),
    (uid, 1500, 'Practo Consultation', 'health', 'upi', '2026-05-24 10:30:00+05:30', 'manual'),
    (uid, 420, 'Indian Oil - Petrol', 'transport', 'card', '2026-05-25 18:15:00+05:30', 'manual'),
    (uid, 900, 'Barbeque Nation', 'food', 'upi', '2026-05-27 20:30:00+05:30', 'manual'),
    (uid, 650, 'Reliance Digital', 'shopping', 'card', '2026-05-29 14:00:00+05:30', 'manual'),

    -- April 2026
    (uid, 15000, 'Rent Transfer', 'bills', 'netbanking', '2026-04-01 09:00:00+05:30', 'manual'),
    (uid, 1800, 'Electricity Bill', 'bills', 'upi', '2026-04-03 10:00:00+05:30', 'manual'),
    (uid, 550, 'Swiggy', 'food', 'upi', '2026-04-04 12:45:00+05:30', 'manual'),
    (uid, 3800, 'Amazon', 'shopping', 'card', '2026-04-06 16:00:00+05:30', 'manual'),
    (uid, 320, 'Ola', 'transport', 'upi', '2026-04-08 09:00:00+05:30', 'manual'),
    (uid, 2900, 'DMart', 'groceries', 'cash', '2026-04-10 11:30:00+05:30', 'manual'),
    (uid, 500, 'Netflix', 'entertainment', 'card', '2026-04-12 00:01:00+05:30', 'manual'),
    (uid, 1200, 'Zomato', 'food', 'upi', '2026-04-14 19:30:00+05:30', 'manual'),
    (uid, 700, 'IRCTC', 'transport', 'card', '2026-04-16 07:00:00+05:30', 'manual'),
    (uid, 4800, 'Croma', 'shopping', 'card', '2026-04-18 15:30:00+05:30', 'manual'),
    (uid, 1600, 'MedPlus Pharmacy', 'health', 'upi', '2026-04-20 10:15:00+05:30', 'manual'),
    (uid, 2400, 'Blinkit', 'groceries', 'upi', '2026-04-22 09:00:00+05:30', 'manual'),
    (uid, 350, 'Chaayos', 'food', 'upi', '2026-04-24 16:45:00+05:30', 'manual'),
    (uid, 1100, 'PVR Cinemas', 'entertainment', 'upi', '2026-04-26 18:00:00+05:30', 'manual'),
    (uid, 2000, 'Airtel Recharge', 'bills', 'upi', '2026-04-28 10:00:00+05:30', 'manual');

    -- Create a demo goal
    INSERT INTO goals (user_id, label, target_amount, current_amount, deadline, status) VALUES
    (uid, 'Emergency Fund', 100000, 35000, '2026-12-31', 'active'),
    (uid, 'New Laptop', 80000, 52000, '2026-09-30', 'active');

END $$;
