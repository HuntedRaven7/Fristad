# 업데이트

Fristad와 패키지는 Fristad 메뉴(`Super + Space`)의 _Update > Fristad_를 통해 최신 상태로 유지됩니다.


새 릴리스가 나오면 시계 오른쪽에 원형 화살표 아이콘이 나타납니다. 이를 클릭하면 업데이트 과정이 시작됩니다.

![update-available](images/update-available.webp)

### 네 가지 채널


하지만 그런 잠재적인 문제를 찾는 데 도움을 주고 싶다면 edge 채널을 실행할 수 있습니다. 그러면 Fristad 패키지가 최신 개발 빌드를 따르고, 최신 Arch 패키지가 나오는 즉시 업데이트할 수 있습니다. Linux에 익숙하고 문제가 생긴 시스템을 복구하는 방법을 아는 경우에만 이렇게 하세요.

새로운 메이저 릴리스가 나오기 전에는 RC 채널을 사용해 최종 검증을 진행합니다. 마지막 다듬질을 돕는 데 관심이 있다면 Discord의 #fristad-release-candidates에 놀러 오세요.

마지막으로 dev 채널이 있는데, 이 채널은 Fristad를 `~/fristad`에 있는 소스 코드 git 체크아웃에 직접 연결하고 edge 패키지와 결합합니다. 숙련된 Linux 사용자이고, Fristad를 직접 개발하고 있으며, 고장도 감수할 의향이 있는 경우에만 이 채널을 사용하세요.

Fristad 메뉴의 _Update > Channel_을 사용해 채널을 전환할 수 있습니다(터미널에서는 `fristad channel set <stable|rc|edge|dev>`를 사용하고, 현재 어디에 있는지 보려면 `fristad channel current`를 사용합니다).

### 커널 전환

Fristad는 자체 `linux-fristad` 커널로 부팅하지만, 기본 Arch `linux` 커널이나 테스트 중인 실험 빌드처럼 다른 커널도 함께 설치해 둘 수 있습니다. 커널이 두 개 이상 있으면 Fristad 메뉴의 _Update > Kernel_에 커널 목록이 표시되고, 기본으로 부팅되는 커널 옆에 체크 표시가 붙습니다. 다른 커널을 선택하고 비밀번호를 한 번 입력하면 다음 재시작 후 그 커널로 부팅됩니다. 다른 커널은 부팅 메뉴에 그대로 남아 있으므로, 새 기본값이 문제를 일으키면 직접 골라 부팅할 수도 있습니다. 터미널에서는 현재 기본값을 보려면 `fristad kernel`, 설치된 항목을 보려면 `fristad kernel list`, 전환하려면 `fristad kernel set <kernel>`을 사용합니다.

### 펌웨어 업데이트

오래되는 것은 패키지만이 아닙니다. 많은 노트북과 주변 기기가 Linux Vendor Firmware Service를 통해 BIOS, SSD, 도크 펌웨어를 제공하며, Fristad 메뉴의 _Update > Firmware_를 사용하면 하드웨어에 대기 중인 항목을 가져와 설치할 수 있습니다. 처음 실행하면 `fwupd`가 설치됩니다. 많은 펌웨어는 재부팅 중에만 쓸 수 있으므로, 재부팅하라는 요청을 받아도 놀라지 마세요.

BIOS 자체에서 설정을 변경해야 할 때는 시스템 메뉴(`Super + Escape`)에서 `Alt`를 누르고 있으면 _Reboot_가 _Reboot to BIOS_로 바뀌어, 부팅 시 알맞은 키를 눌러 잡을 필요 없이 펌웨어 설정으로 바로 재시작합니다. 터미널에서는 `fristad system firmware`를 사용합니다.

### 직접 pacman/yay 업데이트에 대한 경고

Arch에 이미 익숙하다면 직접 `pacman -Syu`나 `yay -Syu`를 실행하고 싶을 수 있지만, 그렇게 하면 Fristad가 새 패키지와 함께 실행하는 스냅샷, 마이그레이션, 구성 업데이트를 놓치게 됩니다. 그래서 Fristad는 실제로 직접 시스템 업그레이드를 중단시키고 대신 `fristad update`를 사용하라고 안내합니다. (정말로 자신이 무엇을 하고 있는지 안다면, 가드가 단일 트랜잭션에 한해 이를 우회하는 방법을 알려줄 것입니다.)

### 문제가 생긴 업데이트 롤백하기

업데이트를 한 뒤 문제가 생기면, 업데이트 전에 찍은 스냅샷으로 시스템을 롤백할 수 있습니다. 재시작한 뒤 부팅 로딩 메뉴에서 업데이트를 시작하기 전의 스냅샷을 선택하기만 하면 됩니다.

![bootloader](images/bootloader.webp)

어쩌다 구성 파일이 손상되었다면, 터미널에서 `fristad reinstall`을 사용해 Fristad를 재설치할 수도 있습니다. 그러면 모든 기본 Fristad 패키지가 재설치되고, stable(Apple Silicon에서는 edge)로 전환되며, 너무 새로운 패키지는 다운그레이드되고, 모든 구성 파일이 초기화됩니다. 이 과정에서 Fristad 기본값에 대한 사용자 구성 변경 사항이 모두 덮어씌워진다는 점에 유의하세요!
