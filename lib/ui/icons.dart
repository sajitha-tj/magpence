import 'package:material_ui/material_ui.dart';
import 'package:path_parsing/path_parsing.dart';

/// Magpence's own line icons, drawn on a 24 by 24 grid.
const _paths = <String, String>{
  // Categories and accounts
  'food': 'M7 3v8M4.5 3v4.5a2.5 2.5 0 0 0 5 0V3M7 11v10M17 3c-2 1-3 3.5-3 6.5V13h3m0-10v18',
  'cart': 'M3 10h18l-2 10H5L3 10zM8 10l3-6M16 10l-3-6',
  'bus': 'M5 4h14v13H5zM5 11h14M8 17v3M16 17v3',
  'house': 'M3 11l9-7 9 7M6 9.5V20h12V9.5M10 20v-5h4v5',
  'sofa': 'M5 11V8a3 3 0 0 1 3-3h8a3 3 0 0 1 3 3v3M3 13a2 2 0 0 1 4 0v2h10v-2a2 2 0 0 1 4 0v5H3zM6 18v2M18 18v2',
  'play': 'M3 5h18v14H3zM10 9l5 3-5 3z',
  'bolt': 'M13 3L5 14h6l-1 7 8-11h-6l1-7z',
  'heart':
      'M12 20s-8-5-8-11a4.5 4.5 0 0 1 8-2.8A4.5 4.5 0 0 1 20 9c0 6-8 11-8 11z',
  'bag': 'M5 8h14l1 13H4L5 8zM9 8V6a3 3 0 0 1 6 0v2',
  'ticket': 'M3 7h18v4a2 2 0 0 0 0 4v3H3v-3a2 2 0 0 0 0-4V7zM14 7v11',
  'book': 'M4 5c3-1 6-1 8 1 2-2 5-2 8-1v14c-3-1-6-1-8 1-2-2-5-2-8-1V5zM12 6v14',
  'case': 'M3 8h18v12H3zM9 8V5h6v3M3 13h18',
  'laptop': 'M5 5h14v10H5zM2 19h20',
  'percent': 'M6 18L18 6M7.5 9a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3zM16.5 18a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3z',
  'gift': 'M4 11h16v9H4zM3 7h18v4H3zM12 7v13M12 7c-5 0-5-4-3-4s3 4 3 4 1-4 3-4 2 4-3 4',
  'coffee': 'M5 9h12v6a5 5 0 0 1-5 5h-2a5 5 0 0 1-5-5zM17 10h2a2 2 0 0 1 0 5h-2M9 3v3M13 3v3',
  'car': 'M4 16v-4l2-6h12l2 6v4zM4 12h16M6 16v3M18 16v3M7.5 14h.01M16.5 14h.01',
  'fuel': 'M5 21V4h9v17M3 21h13M5 10h9M14 12h2a2 2 0 0 1 2 2v2a1.5 1.5 0 0 0 3 0V9l-3-3',
  'plane': 'M21 4L3 11l6 3 3 6 9-16zM9 14l5-4',
  'phone': 'M7 3h10v18H7zM11 18h2',
  'paw': 'M12 12c-3 0-5 3-5 5.5S9 20 12 20s5 0 5-2.5S15 12 12 12zM6 10h.01M10 6h.01M14 6h.01M18 10h.01',
  'dumbbell': 'M3 10v4M6 7v10M18 7v10M21 10v4M6 12h12',
  'shield': 'M12 3l8 3v6c0 5-4 8-8 9-4-1-8-4-8-9V6z',
  'star':
      'M12 3l2.7 5.7 6.3.8-4.6 4.3 1.2 6.2L12 17l-5.6 3 1.2-6.2L3 9.5l6.3-.8z',
  'wrench': 'M14 7a4 4 0 0 1 5-3.8L16.5 6l1.5 1.5L20.8 5A4 4 0 0 1 15 10.5L7 19a2 2 0 0 1-3-3z',
  'tag': 'M4 4h8l8 8-8 8-8-8V4zM8 8h.01',
  'dots': 'M5 12h.01M12 12h.01M19 12h.01',
  'wallet': 'M4 7h15v12H4zM4 7l11-3v3M15 13h.01',
  'bank': 'M3 9l9-5 9 5zM5 9v8M10 9v8M14 9v8M19 9v8M3 20h18',
  'card': 'M3 6h18v13H3zM3 10h18M7 15h3',
  'coins': 'M9 13a5 5 0 1 0 0-10 5 5 0 0 0 0 10zM16.5 9.2A6 6 0 1 1 9.2 16.5',
  // Food and drink
  'cake': 'M4 20v-7a2 2 0 0 1 2-2h12a2 2 0 0 1 2 2v7M3 20h18M4 15.5c1.3 0 1.3 1.2 2.7 1.2s1.3-1.2 2.6-1.2 1.4 1.2 2.7 1.2 1.3-1.2 2.7-1.2 1.3 1.2 2.6 1.2 1.4-1.2 2.7-1.2M12 11V7.5M12 4.5V4',
  'pizza': 'M4 6c5-2.6 11-2.6 16 0L12 21zM5.4 8.7c4-1.8 9.2-1.8 13.2 0M10.5 12.5h.01M13.8 11.8h.01M12 16h.01',
  'icecream': 'M7 11a5 5 0 1 1 10 0M6 11h12l-6 10zM9.2 16l4.3-5M14.8 16l-4.3-5',
  'drink': 'M4 4h16l-8 9zM12 13v7M8 20h8M6.7 7h10.6',
  'fruit': 'M12 8c-2-1.6-7-1.2-7 4.5C5 17 8 21 10 21c1 0 1.2-.5 2-.5s1 .5 2 .5c2 0 5-4 5-8.5C19 6.8 14 6.4 12 8zM12 8c0-2.5 1-4.2 3-5',
  'burger': 'M4 10.5a8 6.5 0 0 1 16 0zM3 14h18M5 17.5h14a3 3 0 0 1-3 3H8a3 3 0 0 1-3-3zM9.5 7.5h.01M13.5 7h.01',
  'bread': 'M7 20V12a4 4 0 0 1-1-7.5h12A4 4 0 0 1 17 12v8zM10.5 9v.01M13.5 12v.01M10.5 15.5v.01',
  // Getting around
  'bike': 'M6 19a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7zM18 19a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7zM6 15.5L9.5 9H16l2 6.5M9.5 9l3 6.5H6M12.5 15.5L16 9l-1-3h2.5M8 6.5h3',
  'tuktuk': 'M4.5 17H3V9c0-2.5 1.5-4 4-4h8.5l3.5 7 2 1.5V17h-1.5M9.5 17H15M3 8.5h14M3 12.5h5.5V15M13 17v-5h6M7 19.3a2.3 2.3 0 1 0 0-4.6 2.3 2.3 0 0 0 0 4.6zM17.3 19.3a2.3 2.3 0 1 0 0-4.6 2.3 2.3 0 0 0 0 4.6z',
  'train': 'M6 4h12a1 1 0 0 1 1 1v10a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V5a1 1 0 0 1 1-1zM5 11h14M12 4v7M8.5 14h.01M15.5 14h.01M8.5 17L6 21M15.5 17l2.5 4',
  'parking': 'M4 4h16v16H4zM9.5 16.5v-9H13a2.7 2.7 0 0 1 0 5.4H9.5',
  'map': 'M3 6l6-2 6 2 6-2v14l-6 2-6-2-6 2zM9 4v14M15 6v14',
  'taxi': 'M4 17v-4l2-5h12l2 5v4zM4 13h16M6 17v3M18 17v3M9.5 8V4.5h5V8M7.5 15h.01M16.5 15h.01',
  'ship': 'M3 15h18l-2.5 5h-13zM6 15v-4h12v4M9 11V7h5v4M11.5 7V3.5',
  // Home and bills
  'water': 'M12 3c3.5 4.2 6 7.3 6 11a6 6 0 0 1-12 0c0-3.7 2.5-6.8 6-11zM9.5 14a2.5 2.5 0 0 0 2.5 2.5',
  'wifi': 'M3 9.5a13 13 0 0 1 18 0M6 13a8.5 8.5 0 0 1 12 0M9 16.3a4.3 4.3 0 0 1 6 0M12 19.5h.01',
  'tv': 'M3 7h18v12H3zM8 3l4 4 4-4M8 22h8',
  'bulb': 'M9 17c0-2-3-3.5-3-7.5a6 6 0 0 1 12 0c0 4-3 5.5-3 7.5zM9.5 20.5h5',
  'washer': 'M5 3h14v18H5zM5 7.5h14M8 5.3h.01M12 18a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM8.3 14.5c1.3-1.2 2.5-1 3.7 0s2.4 1 3.7 0',
  'key': 'M8 20a4.5 4.5 0 1 0 0-9 4.5 4.5 0 0 0 0 9zM11.2 12.3L20 3.5M16 7.5l3 3M13.5 10l2 2',
  'bed': 'M3 5v14M3 16h18M21 19v-6a3 3 0 0 0-3-3h-7v6M7 12.5a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3z',
  'plant': 'M12 14V8M12 11c-4 0-6-2-6-6 4 0 6 2 6 6zM12 9c0-3 2-5 6-5 0 3.5-2 5-6 5zM6 14h12l-1.5 7h-9z',
  'gas': 'M6 10a3 3 0 0 1 3-3h6a3 3 0 0 1 3 3v8a2.5 2.5 0 0 1-2.5 2.5h-7A2.5 2.5 0 0 1 6 18zM8.5 7V3.5h7V7M12 7V5.5M6 13.5h12',
  'clean': 'M8 11h6l1.5 3v7h-9v-7zM9 11V7.5h4V11M9 7.5V4h5l2.5 2.5M19 4h.01M19.5 7h.01M6.5 16.5h9',
  // Health and care
  'pill': 'M5 12.5L12.5 5a4.6 4.6 0 0 1 6.5 6.5L11.5 19A4.6 4.6 0 0 1 5 12.5zM8.8 8.8l6.5 6.5',
  'medical': 'M9 3h6v6h6v6h-6v6H9v-6H3V9h6z',
  'tooth': 'M12 6c-1.5-1-3-2-4.7-2C5 4 4 6 4 8.5c0 2 1 3.5 1.5 5.5S6.5 20.5 8 20.5c2 0 1.5-6 4-6s2 6 4 6c1.5 0 2-4.5 2.5-6.5S20 10.5 20 8.5C20 6 19 4 16.7 4 15 4 13.5 5 12 6z',
  'scissors': 'M6.5 9a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5zM6.5 20a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5zM8.5 8L20 18.5M8.5 16L20 5.5',
  'baby': 'M4 11h16a8 7 0 0 1-16 0zM12 11V4a8 7 0 0 1 8 7M4 11L3 7H1.5M8 21.5a1.3 1.3 0 1 0 0-2.6 1.3 1.3 0 0 0 0 2.6zM16 21.5a1.3 1.3 0 1 0 0-2.6 1.3 1.3 0 0 0 0 2.6z',
  'people': 'M9 11a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7zM2.5 20v-1a5 5 0 0 1 5-5h3a5 5 0 0 1 5 5v1M16 4.3a3.5 3.5 0 0 1 0 6.4M18 14.2a5 5 0 0 1 3.5 4.8v1',
  'beauty': 'M8 12h8v9H8zM9.5 12V8h5v4M9.5 8V5l5-2.5V8',
  'ring':
      'M12 21a6 6 0 1 0 0-12 6 6 0 0 0 0 12zM12 9L8.5 5.5l1.5-2.5h4l1.5 2.5z',
  'flower': 'M12 10.5a2 2 0 1 0 0-4 2 2 0 0 0 0 4zM12 6.5a2.2 2.2 0 1 1 2-1.2 2.2 2.2 0 1 1 .5 4.2 2.2 2.2 0 1 1-2.5 1 2.2 2.2 0 1 1-2.5-1 2.2 2.2 0 1 1 .5-4.2A2.2 2.2 0 1 1 12 6.5M12 13.5V21M12 19c2.5 0 4.5-1 5-3.5',
  // Shopping and fun
  'shirt':
      'M8.5 4L3 7l2 4.5 2.5-1V20h9v-9.5l2.5 1L21 7l-5.5-3a3.5 3.5 0 0 1-7 0z',
  'glasses': 'M6.5 18a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7zM17.5 18a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7zM10 14c1.2-1 2.8-1 4 0M3 14l2-8h2M21 14l-2-8h-2',
  'music': 'M9 17.5V5l11-2v12.5M6.5 20a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5zM17.5 18a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5z',
  'game': 'M7.5 7h9a5 5 0 0 1 4.9 4.2l.6 4.3a2.5 2.5 0 0 1-4.5 1.7L16 15H8l-1.5 2.2A2.5 2.5 0 0 1 2 15.5l.6-4.3A5 5 0 0 1 7.5 7zM8.5 9.5v3M7 11h3M15 11h.01M17 11h.01',
  'camera': 'M3 7h4.5L9 4.5h6L16.5 7H21v12.5H3zM12 16.5a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7z',
  'ball': 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM12 8l3.8 2.8-1.4 4.4H9.6l-1.4-4.4zM12 8V3M15.8 10.8l4.7-1.5M14.4 15.2l2.9 4M9.6 15.2l-2.9 4M8.2 10.8L3.5 9.3',
  'balloon': 'M12 15c-3.5 0-6-3-6-6.3a6 6 0 0 1 12 0C18 12 15.5 15 12 15zM12 15l-1.5 2h3zM12 17c0 2-2 2-1 5M9 8.5A3 3 0 0 1 11.5 6',
  'dice': 'M5 4h14a1 1 0 0 1 1 1v14a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V5a1 1 0 0 1 1-1zM8.5 8.5h.01M15.5 8.5h.01M12 12h.01M8.5 15.5h.01M15.5 15.5h.01',
  'news': 'M3 5h14v15H5a2 2 0 0 1-2-2zM17 9h4v9a2 2 0 0 1-4 0M6.5 9h7M6.5 12.5h7M6.5 16h4',
  // Work, money and giving
  'school':
      'M2 9.5L12 5l10 4.5L12 14zM6 11.5V17c3.5 2.7 8.5 2.7 12 0v-5.5M22 9.5V15',
  'pencil': 'M4 20l1-5L16 4l4 4L9 19zM13.5 6.5l4 4',
  'receipt': 'M5 3l2.3 1.5L9.7 3 12 4.5 14.3 3l2.4 1.5L19 3v18l-2.3-1.5L14.3 21 12 19.5 9.7 21l-2.4-1.5L5 21zM9 9.5h6M9 14h6',
  'growth': 'M3 17l6-6 4 4 8-8M15.5 7H21v5.5',
  'umbrella': 'M3 12a9 9 0 0 1 18 0zM12 12v6.5a2.2 2.2 0 0 1-4.4 0',
  'give': 'M12 11.5S7.5 9 7.5 5.9A2.5 2.5 0 0 1 12 4.5a2.5 2.5 0 0 1 4.5 1.4C16.5 9 12 11.5 12 11.5zM3 14h4l3 1.5h3.5a1.5 1.5 0 0 1 0 3H10M14.8 17l4-2a1.6 1.6 0 0 1 1.7 2.7L14 21.5 7 20H3',
  'bell': 'M6 16v-5a6 6 0 0 1 12 0v5l2 2H4zM10 21h4',
  'globe': 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM3 12h18M12 3c-5 5.5-5 12.5 0 18M12 3c5 5.5 5 12.5 0 18',
  'cash': 'M2.5 6h19v12h-19zM12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6zM6 9.5v.01M18 14.5v.01',
  'piggy': 'M5 9.5A7 5.5 0 0 1 11 6h3.5L18 4v3.7a6 6 0 0 1 1.7 2.8H21.5v4h-2A7 7 0 0 1 17 17v3h-3v-2h-3.5v2h-3v-3A6 6 0 0 1 5 9.5zM5 11c-1.5 0-2.5-.8-2.5-2.3M15.5 11h.01M9.5 9.3h3',
  'calculator': 'M5 3h14v18H5zM8 6.5h8v3.5H8zM8.5 13.5h.01M12 13.5h.01M15.5 13.5h.01M8.5 17h.01M12 17h.01M15.5 17h.01',
  'scales': 'M12 3v17M8 20h8M5 6.5h14M5 6.5l-3 7a3 3 0 0 0 6 0zM19 6.5l-3 7a3 3 0 0 0 6 0z',
  'target': 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM12 16.5a4.5 4.5 0 1 0 0-9 4.5 4.5 0 0 0 0 9zM12 12h.01',
  'candle': 'M8.5 12h7v9h-7zM12 12v-2M12 10c-1.7 0-2.7-1.1-2.7-2.6C9.3 5.7 11 5 12 2.5c1 2.5 2.7 3.2 2.7 4.9C14.7 8.9 13.7 10 12 10zM5 21h14',
  // Other
  'truck': 'M2.5 6H14v11H9.5M5 17H2.5V6M14 10h4l3.5 3.5V17H19.5M15 17h-1M7.2 19.3a2.2 2.2 0 1 0 0-4.4 2.2 2.2 0 0 0 0 4.4zM17.2 19.3a2.2 2.2 0 1 0 0-4.4 2.2 2.2 0 0 0 0 4.4z',
  'parcel':
      'M12 3l8 4.5v9L12 21l-8-4.5v-9zM4 7.5l8 4.5 8-4.5M12 12v9M8 5.2l8 4.6',
  'cloud': 'M7 19a4.5 4.5 0 0 1-.6-9A6 6 0 0 1 18 9.5a4.8 4.8 0 0 1-.8 9.5z',
  'question': 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM9.3 9.5a2.7 2.7 0 1 1 4 2.4c-.9.5-1.3 1-1.3 2M12 17h.01',
  // The app itself
  'home': 'M3 11l9-7 9 7M6 9.5V20h12V9.5',
  'list': 'M8 6h12M8 12h12M8 18h12M4 6h.01M4 12h.01M4 18h.01',
  'grip': 'M9 5.2a.8.8 0 1 0 0 1.6.8.8 0 0 0 0-1.6zM9 11.2a.8.8 0 1 0 0 1.6.8.8 0 0 0 0-1.6zM9 17.2a.8.8 0 1 0 0 1.6.8.8 0 0 0 0-1.6zM15 5.2a.8.8 0 1 0 0 1.6.8.8 0 0 0 0-1.6zM15 11.2a.8.8 0 1 0 0 1.6.8.8 0 0 0 0-1.6zM15 17.2a.8.8 0 1 0 0 1.6.8.8 0 0 0 0-1.6z',
  'chart': 'M5 20v-8M12 20V4M19 20v-5',
  'sliders': 'M4 7h10M18 7h2M4 17h2M10 17h10M16 9.5a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5zM8 19.5a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5z',
  'search': 'M11 18a7 7 0 1 0 0-14 7 7 0 0 0 0 14zM16 16l5 5',
  'lock': 'M6 11h12v9H6zM8.5 11V7.5a3.5 3.5 0 0 1 7 0V11M12 14.5v2',
  'widgets': 'M4 4h7v7H4zM13 4h7v7h-7zM4 13h7v7H4zM13 13h7v7h-7z',
  'filter': 'M4 6h16M7 12h10M10 18h4',
  'plus': 'M12 5v14M5 12h14',
  'close': 'M6 6l12 12M18 6L6 18',
  'pause': 'M9 5v14M15 5v14',
  'left': 'M15 5l-7 7 7 7',
  'right': 'M9 5l7 7-7 7',
  'next': 'M4 12h16M13 5l7 7-7 7',
  'down': 'M6 9l6 6 6-6',
  'check': 'M5 12l5 5 9-10',
  'edit': 'M4 20l1-5L16 4l4 4L9 19z',
  'note': 'M5 4h14v16H5zM9 9h6M9 13h6',
  'trash': 'M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13M10 11v5M14 11v5',
  'restore': 'M4 12a8 8 0 1 0 3-6.2M4 4v4h4',
  'swap': 'M4 8h15l-4-4M20 16H5l4 4',
  'currency': 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM15 9c-1-1.5-5.5-1.5-5.5.8 0 2.4 5 1.4 5 4 0 2.4-4.5 2.4-5.5.7M12 6.5v11',
  'code': 'M8 7l-5 5 5 5M16 7l5 5-5 5M13.5 5l-3 14',
  'up': 'M12 15V4M7.5 8.5L12 4l4.5 4.5M4 15v5h16v-5',
  'into': 'M12 4v11M7.5 10.5L12 15l4.5-4.5M4 15v5h16v-5',
  'save': 'M5 4h11l3 3v13H5zM8 4v5h7V4M8 20v-6h8v6',
  'date': 'M4 6h16v14H4zM4 10h16M8 3v5M16 3v5',
  'time': 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM12 7v5l3 2',
  'info': 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM12 11v5M12 8h.01',
  'palette': 'M12 3a9 9 0 1 0 0 18c1.6 0 2.1-1.1 1.7-2.3-.5-1.5.3-2.7 1.9-2.7H18a3 3 0 0 0 3-3c0-5.6-4-10-9-10zM7.5 12h.01M9.5 8h.01M14.5 8h.01',
  'gauge': 'M4 18a8 8 0 1 1 16 0M12 18l4-6',
  'repeat':
      'M5 11a7 7 0 0 1 12-4l2 2M19 5v4h-4M19 13a7 7 0 0 1-12 4l-2-2M5 19v-4h4',
  'minus': 'M5 12h14',
  'box':
      'M5 11l7 2.4 7-2.4v7.2L12 21l-7-2.8zM12 13.4V21M5 11L2.4 8.3l6.9-2.1'
      'L12 8.3l2.7-2.1 6.9 2.1L19 11M12 8.3L5 11M12 8.3L19 11M9.6 4.5V3.3'
      'M12 3.9V1.8M14.4 4.5V3.3',
  'archive': 'M3 5h18v4H3zM5 9v11h14V9M10 13h4',
};

/// The icons offered for a category, under their headings.
const iconGroups = {
  'Food and drink': [
    'food', 'cart', 'coffee', 'cake', 'pizza', 'icecream', 'drink', 'fruit', //
    'burger', 'bread',
  ],
  'Getting around': [
    'bus', 'car', 'fuel', 'plane', 'bike', 'tuktuk', 'train', 'parking', //
    'map', 'taxi', 'ship',
  ],
  'Home and bills': [
    'house', 'bolt', 'sofa', 'phone', 'wrench', 'water', 'wifi', 'tv', //
    'bulb', 'washer', 'key', 'bed', 'plant', 'gas', 'clean',
  ],
  'Health and care': [
    'heart', 'dumbbell', 'paw', 'pill', 'medical', 'tooth', 'scissors', //
    'baby', 'people', 'beauty', 'ring', 'flower',
  ],
  'Shopping and fun': [
    'bag', 'gift', 'ticket', 'play', 'star', 'shirt', 'glasses', 'music', //
    'game', 'camera', 'ball', 'balloon', 'dice', 'news',
  ],
  'Work, money and giving': [
    'book', 'case', 'laptop', 'percent', 'coins', 'shield', 'school', //
    'pencil', 'receipt', 'growth', 'umbrella', 'give', 'bell', 'globe',
    'cash', 'piggy', 'calculator', 'scales', 'target', 'candle', 'bank',
    'card', 'wallet', 'swap',
  ],
  'Other': [
    'truck', 'parcel', 'cloud', 'question', 'repeat', 'restore', 'tag', //
    'dots',
  ],
};

/// The icons offered for an account.
const accountIcons = [
  'wallet', 'bank', 'card', 'phone', 'coins', 'shield', 'star', 'house', //
];

/// What a screen reader calls an icon, where its own name doesn't say it.
const _spokenNames = {
  'icecream': 'Ice cream',
  'drink': 'Drinks',
  'bike': 'Bicycle',
  'tuktuk': 'Three-wheeler',
  'wifi': 'Internet',
  'tv': 'TV',
  'bulb': 'Light bulb',
  'washer': 'Washing machine',
  'pill': 'Medicine',
  'medical': 'Medical care',
  'baby': 'Pram',
  'shirt': 'Clothes',
  'game': 'Games',
  'ball': 'Football',
  'growth': 'Rising line',
  'give': 'Donations',
  'burger': 'Fast food',
  'bread': 'Bakery',
  'taxi': 'Taxi',
  'ship': 'Boat',
  'gas': 'Cooking gas',
  'clean': 'Cleaning',
  'beauty': 'Beauty',
  'ring': 'Jewellery',
  'flower': 'Flowers',
  'balloon': 'Parties',
  'dice': 'Lottery',
  'news': 'News',
  'cash': 'Cash',
  'piggy': 'Savings',
  'calculator': 'Tax',
  'scales': 'Legal',
  'target': 'Goals',
  'candle': 'Worship',
  'bank': 'Bank',
  'card': 'Card',
  'wallet': 'Wallet',
  'swap': 'Transfers',
  'truck': 'Delivery',
  'parcel': 'Parcels',
  'cloud': 'Cloud storage',
  'question': 'Not sure',
  'repeat': 'Subscriptions',
  'restore': 'Refunds',
};

String spokenName(String icon) => _spokenNames[icon] ?? icon;

class MagIcon extends StatelessWidget {
  const MagIcon(
    this.name, {
    super.key,
    this.size = 22,
    this.color,
    this.weight = 1.8,
  });

  final String name;
  final double size;

  /// How thick the lines are, on the grid.
  final double weight;
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _StrokePainter(
      _pathFor(name),
      color ?? IconTheme.of(context).color ?? context.defaultInk,
      weight,
    ),
  );
}

extension on BuildContext {
  Color get defaultInk => Theme.of(this).colorScheme.onSurface;
}

final _cache = <String, Path>{};

Path _pathFor(String name) =>
    _cache.putIfAbsent(name, () => parsePath(_paths[name] ?? _paths['tag']!));

/// Draws the icon [name] at [at] in a larger picture.
void paintIcon(
  Canvas canvas,
  String name,
  Offset at,
  double size,
  Color color,
  double weight,
) {
  canvas
    ..save()
    ..translate(at.dx, at.dy);
  _StrokePainter(
    _pathFor(name),
    color,
    weight,
  ).paint(canvas, Size.square(size));
  canvas.restore();
}

/// The lines of an icon for Android to draw: only absolute M, L, C and Z, on
/// the grid of 24 by 24.
String iconLines(String name) {
  final sink = _LineSink();
  writeSvgPathDataToPath(_paths[name] ?? _paths['tag']!, sink);
  return sink.parts.join(' ');
}

class _LineSink extends PathProxy {
  final parts = <String>[];

  void _add(String letter, List<double> numbers) => parts.add(
    '$letter${numbers.map((n) => (n * 100).round() / 100).join(',')}',
  );

  @override
  void moveTo(double x, double y) => _add('M', [x, y]);

  @override
  void lineTo(double x, double y) => _add('L', [x, y]);

  @override
  void cubicTo(double a, double b, double c, double d, double x, double y) =>
      _add('C', [a, b, c, d, x, y]);

  @override
  void close() => parts.add('Z');
}

class _PathSink extends PathProxy {
  final path = Path();

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);
  @override
  void lineTo(double x, double y) => path.lineTo(x, y);
  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) => path.cubicTo(x1, y1, x2, y2, x3, y3);
  @override
  void close() => path.close();
}

class _StrokePainter extends CustomPainter {
  _StrokePainter(this.path, this.color, this.weight);

  final Path path;
  final Color color;
  final double weight;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = weight
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_StrokePainter old) =>
      old.path != path || old.color != color || old.weight != weight;
}

/// The portrait of a magpie that is also the icon of the app.
class MagpieLogo extends StatelessWidget {
  const MagpieLogo({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Magpence logo',
    image: true,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.24),
      child: CustomPaint(
        size: Size.square(size),
        painter: const _LogoPainter(),
      ),
    ),
  );
}

/// The colours of the magpie and its background, the same in every theme.
abstract final class Brand {
  static const ink = Color(0xFF14171C);
  static const white = Color(0xFFFFFFFF);
  static const gold = Color(0xFFFFC21F);
  static const blue = Color(0xFF6AABF1);
  static const deepBlue = Color(0xFF1259B8);
}

Path parsePath(String data) {
  final sink = _PathSink();
  writeSvgPathDataToPath(data, sink);
  return sink.path;
}

/// Draws the magpie without a background. It fills a 512 by 512 square, and
/// goes past its left and bottom edges.
void paintMagpie(Canvas canvas) {
  for (final (color, path) in _LogoPainter._shapes) {
    canvas.drawPath(path, Paint()..color = color);
  }
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter();

  /// From back to front.
  static final _shapes = [
    (
      Brand.ink,
      parsePath(
        'M-70 640C-60 600 -30 510 0 350C30 190 116 92 236 92'
        'C312 92 366 138 384 198C424 206 462 226 482 252'
        'C446 268 412 276 378 280C366 344 372 420 404 512L448 640Z',
      ),
    ),
    (
      Brand.white,
      parsePath(
        'M89 624L96 512C104 400 168 326 270 318C262 400 214 470 180 512'
        'L89 640Z',
      ),
    ),
    (
      Brand.blue,
      parsePath(
        'M76 640L180 512C214 470 262 400 270 318C318 372 322 450 306 512'
        'L273 640Z',
      ),
    ),
    (
      Brand.white,
      parsePath('M268 194A24 24 0 1 0 316 194A24 24 0 1 0 268 194Z'),
    ),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..drawRect(Offset.zero & size, Paint()..color = Brand.gold)
      ..scale(size.width / 512);
    paintMagpie(canvas);
  }

  @override
  bool shouldRepaint(_LogoPainter old) => false;
}
