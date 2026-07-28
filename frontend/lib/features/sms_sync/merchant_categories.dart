/// Maps known merchant names/patterns to categories.
/// Keys are lowercase substrings matched against the merchant name or SMS body.
const Map<String, String> merchantCategoryMap = {
  // Food & Dining
  'swiggy': 'food',
  'zomato': 'food',
  'dunzo': 'food',
  'dominos': 'food',
  'pizza hut': 'food',
  'pizzahut': 'food',
  'mcdonalds': 'food',
  'mcdonald': 'food',
  'burger king': 'food',
  'kfc': 'food',
  'starbucks': 'food',
  'cafe coffee day': 'food',
  'ccd': 'food',
  'barbeque nation': 'food',
  'haldiram': 'food',
  'chaayos': 'food',
  'biryani': 'food',
  'restaurant': 'food',
  'food': 'food',
  'cafe': 'food',
  'bakery': 'food',
  'dhaba': 'food',
  'kitchen': 'food',
  'eatery': 'food',
  'dineout': 'food',
  'eatsure': 'food',
  'behrouz': 'food',
  'faasos': 'food',
  'subway': 'food',
  'freshmenu': 'food',
  'rebel foods': 'food',
  'box8': 'food',

  // Groceries
  'bigbasket': 'groceries',
  'blinkit': 'groceries',
  'zepto': 'groceries',
  'jiomart': 'groceries',
  'dmart': 'groceries',
  'd-mart': 'groceries',
  'reliance fresh': 'groceries',
  'more supermarket': 'groceries',
  'spar': 'groceries',
  'nature basket': 'groceries',
  'grofers': 'groceries',
  'grocery': 'groceries',
  'supermarket': 'groceries',
  'kirana': 'groceries',
  'provision': 'groceries',
  'spencers': 'groceries',
  'star bazaar': 'groceries',
  'instamart': 'groceries',

  // Transport
  'uber': 'transport',
  'ola': 'transport',
  'rapido': 'transport',
  'irctc': 'transport',
  'makemytrip': 'transport',
  'goibibo': 'transport',
  'redbus': 'transport',
  'cleartrip': 'transport',
  'yatra': 'transport',
  'indigo': 'transport',
  'spicejet': 'transport',
  'air india': 'transport',
  'vistara': 'transport',
  'metro': 'transport',
  'fastag': 'transport',
  'fuel': 'transport',
  'petrol': 'transport',
  'diesel': 'transport',
  'parking': 'transport',
  'toll': 'transport',
  'iocl': 'transport',
  'bpcl': 'transport',
  'hpcl': 'transport',
  'indian oil': 'transport',
  'bharat petroleum': 'transport',
  'nhai': 'transport',

  // Shopping
  'amazon': 'shopping',
  'flipkart': 'shopping',
  'myntra': 'shopping',
  'ajio': 'shopping',
  'nykaa': 'shopping',
  'meesho': 'shopping',
  'snapdeal': 'shopping',
  'shoppers stop': 'shopping',
  'lifestyle': 'shopping',
  'westside': 'shopping',
  'pantaloons': 'shopping',
  'reliance digital': 'shopping',
  'croma': 'shopping',
  'vijay sales': 'shopping',
  'decathlon': 'shopping',
  'ikea': 'shopping',
  'pepperfry': 'shopping',
  'urban ladder': 'shopping',
  'lenskart': 'shopping',
  'tatacliq': 'shopping',
  'firstcry': 'shopping',
  'bewakoof': 'shopping',

  // Entertainment
  'netflix': 'entertainment',
  'hotstar': 'entertainment',
  'disney': 'entertainment',
  'prime video': 'entertainment',
  'spotify': 'entertainment',
  'youtube': 'entertainment',
  'jiocinema': 'entertainment',
  'sonyliv': 'entertainment',
  'zee5': 'entertainment',
  'bookmyshow': 'entertainment',
  'pvr': 'entertainment',
  'inox': 'entertainment',
  'cinepolis': 'entertainment',
  'gaana': 'entertainment',
  'apple music': 'entertainment',
  'playstation': 'entertainment',
  'steam': 'entertainment',

  // Bills & Utilities
  'electricity': 'bills',
  'electric': 'bills',
  'bescom': 'bills',
  'bses': 'bills',
  'tata power': 'bills',
  'adani': 'bills',
  'water bill': 'bills',
  'gas bill': 'bills',
  'indane': 'bills',
  'mahanagar gas': 'bills',
  'broadband': 'bills',
  'jio': 'bills',
  'airtel': 'bills',
  'vodafone': 'bills',
  'vi ': 'bills',
  'bsnl': 'bills',
  'act fibernet': 'bills',
  'tata sky': 'bills',
  'd2h': 'bills',
  'dish tv': 'bills',
  'hathway': 'bills',
  'recharge': 'bills',
  'postpaid': 'bills',
  'prepaid': 'bills',
  'mobile bill': 'bills',

  // Health
  'apollo': 'health',
  'pharmeasy': 'health',
  '1mg': 'health',
  'netmeds': 'health',
  'medplus': 'health',
  'pharmacy': 'health',
  'chemist': 'health',
  'medical': 'health',
  'hospital': 'health',
  'clinic': 'health',
  'diagnostic': 'health',
  'pathlab': 'health',
  'dr ': 'health',
  'doctor': 'health',
  'dentist': 'health',
  'practo': 'health',
  'cult.fit': 'health',
  'cultfit': 'health',
  'gym': 'health',

  // Education
  'udemy': 'education',
  'coursera': 'education',
  'unacademy': 'education',
  'byjus': 'education',
  'byju': 'education',
  'school': 'education',
  'college': 'education',
  'university': 'education',
  'tuition': 'education',
  'coaching': 'education',
  'book': 'education',
  'kindle': 'education',
  'upgrad': 'education',
  'simplilearn': 'education',
  'skillshare': 'education',

  // Insurance & Finance
  'lic': 'bills',
  'insurance': 'bills',
  'mutual fund': 'bills',
  'sip': 'bills',
  'emi': 'bills',
  'loan': 'bills',
  'premium': 'bills',
  'policy': 'bills',
  'zerodha': 'bills',
  'groww': 'bills',
  'paytm money': 'bills',

  // Rent & Housing
  'rent': 'bills',
  'society': 'bills',
  'maintenance': 'bills',
  'nobroker': 'bills',
};

/// Keyword patterns found in SMS body (not merchant) that hint at a category.
const Map<String, String> bodyKeywordMap = {
  'emi': 'bills',
  'autopay': 'bills',
  'auto-pay': 'bills',
  'standing instruction': 'bills',
  'mandate': 'bills',
  'subscription': 'entertainment',
  'renewal': 'bills',
  'refuel': 'transport',
  'cab': 'transport',
  'ride': 'transport',
  'flight': 'transport',
  'ticket': 'transport',
  'grocery': 'groceries',
  'medicine': 'health',
  'consultation': 'health',
};

/// Attempts to categorize based on the merchant name and SMS body.
/// Returns null if no match found.
String? categorizeLocally(String? merchant, String body) {
  final lowerBody = body.toLowerCase();

  // First try merchant name lookup
  if (merchant != null) {
    final lowerMerchant = merchant.toLowerCase();
    for (final entry in merchantCategoryMap.entries) {
      if (lowerMerchant.contains(entry.key)) return entry.value;
    }
  }

  // Then try matching merchant DB against the full SMS body
  for (final entry in merchantCategoryMap.entries) {
    if (lowerBody.contains(entry.key)) return entry.value;
  }

  // Finally try body keyword patterns
  for (final entry in bodyKeywordMap.entries) {
    if (lowerBody.contains(entry.key)) return entry.value;
  }

  return null;
}
