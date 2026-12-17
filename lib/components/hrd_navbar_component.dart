import 'package:flutter/material.dart';
import 'package:rekanpabrik/pages/page.dart';
import 'package:rekanpabrik/shared/shared.dart';

class HRDnavbarComponent extends StatefulWidget {
  final int initialIndex;

  const HRDnavbarComponent({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<HRDnavbarComponent> createState() => _HRDnavbarComponentState();
}

class _HRDnavbarComponentState extends State<HRDnavbarComponent> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: _buildPage(_selectedIndex),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                spreadRadius: 0,
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 6,
              ),
              child: BottomNavigationBar(
                type: BottomNavigationBarType.fixed,
                backgroundColor: Colors.white,
                items: <BottomNavigationBarItem>[
                  BottomNavigationBarItem(
                    icon: _buildIcon(
                      Icons.home_outlined,
                      Icons.home_rounded,
                      0,
                    ),
                    label: 'Beranda',
                  ),
                  BottomNavigationBarItem(
                    icon: _buildIcon(
                      Icons.people_outline_rounded,
                      Icons.people_rounded,
                      1,
                    ),
                    label: 'Pelamar',
                  ),
                  BottomNavigationBarItem(
                    icon: _buildIcon(
                      Icons.work_outline_rounded,
                      Icons.work_rounded,
                      2,
                    ),
                    label: 'Pasang Lowongan',
                  ),
                  BottomNavigationBarItem(
                    icon: _buildIcon(
                      Icons.history_rounded,
                      Icons.history_rounded,
                      3,
                    ),
                    label: 'Riwayat',
                  ),
                  BottomNavigationBarItem(
                    icon: _buildIcon(
                      Icons.person_outline_rounded,
                      Icons.person_rounded,
                      4,
                    ),
                    label: 'Profil',
                  ),
                ],
                currentIndex: _selectedIndex,
                selectedLabelStyle: const TextStyle(
                  fontFamily: 'poppins',
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontFamily: 'poppins',
                  fontWeight: FontWeight.w500,
                  fontSize: 11,
                ),
                selectedItemColor: darkMaroon,
                unselectedItemColor: greyColor,
                onTap: _onItemTapped,
                elevation: 0,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIcon(
    IconData unselectedIcon,
    IconData selectedIcon,
    int index,
  ) {
    final bool isSelected = _selectedIndex == index;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: isSelected
            ? darkMaroon.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(
        isSelected ? selectedIcon : unselectedIcon,
        size: 22,
        color: isSelected ? darkMaroon : greyColor,
      ),
    );
  }

  Widget _buildPage(int index) {
    switch (index) {
      case 0:
        return Homepagehrd(onTabChange: _onItemTapped);
      case 1:
        return const Cekpelamar();
      case 2:
        return const Postjob();
      case 3:
        return const Posthistory();
      case 4:
      default:
        return const Profilehrd();
    }
  }
}
