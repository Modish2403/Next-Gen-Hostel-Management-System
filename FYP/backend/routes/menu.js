const express = require('express');
const router = express.Router();
const Menu = require('../models/Menu');

// Get full weekly menu
router.get('/', async (req, res) => {
    console.log('GET /api/menu - Fetching menu');
    try {
        const menu = await Menu.find({});
        console.log(`Found ${menu.length} menu items`);
        res.json(menu);
    } catch (error) {
        console.error('Error in GET /api/menu:', error);
        res.status(500).json({ error: error.message });
    }
});

// Update or Create menu for a specific day
router.post('/', async (req, res) => {
    console.log('POST /api/menu - Updating day:', req.body.day);
    try {
        const { day, breakfast, lunch, snacks, dinner } = req.body;
        const menu = await Menu.findOneAndUpdate(
            { day },
            { breakfast, lunch, snacks, dinner },
            { new: true, upsert: true }
        );
        res.status(200).json(menu);
    } catch (error) {
        console.error('Error in POST /api/menu:', error);
        res.status(500).json({ error: error.message });
    }
});

// Initialize weekly menu with empty values if it doesn't exist
router.post('/init', async (req, res) => {
    console.log('POST /api/menu/init - Initializing menu');
    try {
        const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
        const southIndianMenu = {
            'Monday': { breakfast: 'Idli, Sambar, Chutney', lunch: 'Sambar Rice, Poriyal, Appalam', snacks: 'Bisibelebhath, Tea', dinner: 'Dosa, Tomato Chutney' },
            'Tuesday': { breakfast: 'Ven Pongal, Medu Vada', lunch: 'Curd Rice, Pickle, Veg Salad', snacks: 'Medhu Vada, Coffee', dinner: 'Parotta, Veg Salna' },
            'Wednesday': { breakfast: 'Plain Dosa, Sambar', lunch: 'Tamarind Rice, Potato Fry', snacks: 'Onion Pakoda, Tea', dinner: 'Chapati, Mixed Veg Kurma' },
            'Thursday': { breakfast: 'Rava Upma, Coconut Chutney', lunch: 'Lemon Rice, Egg/Veg Fry', snacks: 'Banana Bajji, Coffee', dinner: 'Appam, Coconut Milk' },
            'Friday': { breakfast: 'Puttu, Kadala Curry', lunch: 'Variety Rice, Aviyal', snacks: 'Masala Vada, Tea', dinner: 'Idiyappam, Veg Kurma' },
            'Saturday': { breakfast: 'Masala Dosa, Sambar', lunch: 'Tomato Rice, Onion Raitha', snacks: 'Samosa, Coffee', dinner: 'Veg Pulao, Dal Fry' },
            'Sunday': { breakfast: 'Ghee Roast, Chutney', lunch: 'Veg Biryani, Raitha', snacks: 'Sweet Boli, Tea', dinner: 'Chapati, Paneer Butter Masala' }
        };

        for (const day of days) {
            const existing = await Menu.findOne({ day });
            if (!existing) {
                await Menu.create({ day, ...southIndianMenu[day] });
            }
        }

        const fullMenu = await Menu.find({});
        res.status(200).json(fullMenu);
    } catch (error) {
        console.error('Error in POST /api/menu/init:', error);
        res.status(500).json({ error: error.message, stack: error.stack });
    }
});

// Reset menu to South Indian defaults
router.post('/reset', async (req, res) => {
    console.log('POST /api/menu/reset - Resetting menu to defaults');
    try {
        const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
        const southIndianMenu = {
            'Monday': { breakfast: 'Idli, Sambar, Chutney', lunch: 'Sambar Rice, Poriyal, Appalam', snacks: 'Bisibelebhath, Tea', dinner: 'Dosa, Tomato Chutney' },
            'Tuesday': { breakfast: 'Ven Pongal, Medu Vada', lunch: 'Curd Rice, Pickle, Veg Salad', snacks: 'Medhu Vada, Coffee', dinner: 'Parotta, Veg Salna' },
            'Wednesday': { breakfast: 'Plain Dosa, Sambar', lunch: 'Tamarind Rice, Potato Fry', snacks: 'Onion Pakoda, Tea', dinner: 'Chapati, Mixed Veg Kurma' },
            'Thursday': { breakfast: 'Rava Upma, Coconut Chutney', lunch: 'Lemon Rice, Egg/Veg Fry', snacks: 'Banana Bajji, Coffee', dinner: 'Appam, Coconut Milk' },
            'Friday': { breakfast: 'Puttu, Kadala Curry', lunch: 'Variety Rice, Aviyal', snacks: 'Masala Vada, Tea', dinner: 'Idiyappam, Veg Kurma' },
            'Saturday': { breakfast: 'Masala Dosa, Sambar', lunch: 'Tomato Rice, Onion Raitha', snacks: 'Samosa, Coffee', dinner: 'Veg Pulao, Dal Fry' },
            'Sunday': { breakfast: 'Ghee Roast, Chutney', lunch: 'Veg Biryani, Raitha', snacks: 'Sweet Boli, Tea', dinner: 'Chapati, Paneer Butter Masala' }
        };

        await Menu.deleteMany({});
        for (const day of days) {
            await Menu.create({ day, ...southIndianMenu[day] });
        }

        const fullMenu = await Menu.find({});
        res.status(200).json(fullMenu);
    } catch (error) {
        console.error('Error in POST /api/menu/reset:', error);
        res.status(500).json({ error: error.message, stack: error.stack });
    }
});

module.exports = router;
