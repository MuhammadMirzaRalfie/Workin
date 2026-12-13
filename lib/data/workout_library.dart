import '../models/custom_workout.dart';
import '../models/exercise.dart';

// Nilai MET dari 2024 Adult Compendium of Physical Activities
// (Herrmann et al., J Sport Health Sci 2024;13(1):6–12), kategori calisthenics:
//   02020 berat  = 7.5 (jumping jack, burpee, dsb.)
//   02022 sedang = 3.8 (push-up, sit-up, lunge, dsb.)
//   02024 ringan = 2.8 (crunch, plank, peregangan aktif, dsb.)
// Setiap gerakan dipetakan ke kategori terdekat, jadi kalori tetap perkiraan
// dan cenderung konservatif.
const _metVigorous = 7.5;
const _metModerate = 3.8;
const _metLight = 2.8;

class Exercises {
  // ---------- Kardio & HIIT ----------
  static const jumpingJack = Exercise(
    id: 'jumping_jack',
    name: 'Jumping Jack',
    met: _metVigorous,
    cue: 'Lompat sambil membuka kaki dan mengangkat tangan ke atas kepala.',
    harderId: 'modified_burpee',
    progressionGroup: 'cardio_burpee',
  );
  static const highKnees = Exercise(
    id: 'high_knees',
    name: 'High Knees',
    met: _metVigorous,
    cue: 'Lari di tempat, angkat lutut setinggi pinggang.',
    easierId: 'butt_kicks',
    progressionGroup: 'cardio_stride',
  );
  static const buttKicks = Exercise(
    id: 'butt_kicks',
    name: 'Butt Kicks',
    met: _metVigorous,
    cue: 'Lari di tempat sambil menendangkan tumit bergantian ke arah bokong.',
    easierId: 'stationary_run',
    harderId: 'high_knees',
    progressionGroup: 'cardio_stride',
  );
  static const modifiedBurpee = Exercise(
    id: 'modified_burpee',
    name: 'Burpee (tanpa push-up)',
    met: _metVigorous,
    cue:
        'Jongkok, tangan ke lantai, lempar kaki ke belakang, kembali, lalu '
        'lompat.',
    easierId: 'jumping_jack',
    harderId: 'burpee',
    progressionGroup: 'cardio_burpee',
  );
  static const burpee = Exercise(
    id: 'burpee',
    name: 'Burpee Penuh',
    met: _metVigorous,
    cue:
        'Jongkok, lempar kaki ke plank, lakukan 1 push-up, lompat kaki '
        'kembali, lalu loncat ke atas.',
    easierId: 'modified_burpee',
    progressionGroup: 'cardio_burpee',
  );
  static const mountainClimber = Exercise(
    id: 'mountain_climber',
    name: 'Mountain Climber',
    met: _metVigorous,
    cue:
        'Posisi push-up, tarik lutut ke dada bergantian dengan cepat. '
        'Pinggul tetap rendah.',
  );
  static const skaterJump = Exercise(
    id: 'skater_jump',
    name: 'Skater Jump',
    met: _metVigorous,
    cue:
        'Lompat menyamping dari satu kaki ke kaki lain, ayunkan lengan '
        'untuk menjaga keseimbangan.',
  );
  static const walkInPlace = Exercise(
    id: 'walk_in_place',
    name: 'Jalan di Tempat',
    met: _metLight,
    cue: 'Jalan santai di tempat, atur napas.',
    harderId: 'stationary_run',
    progressionGroup: 'cardio_stride',
  );
  static const warmUpMarch = Exercise(
    id: 'warm_up_march',
    name: 'Jalan di Tempat & Putar Lengan',
    met: _metLight,
    cue:
        'Jalan di tempat sambil memutar lengan ke depan dan ke belakang '
        'untuk menghangatkan sendi.',
  );
  static const coolDownStretch = Exercise(
    id: 'cool_down_stretch',
    name: 'Peregangan Pendinginan',
    met: _metLight,
    cue:
        'Regangkan otot yang tadi dilatih, tahan tiap posisi 15–20 detik, '
        'napas pelan.',
  );

  // ---------- Dorong (dada, bahu, trisep) ----------
  static const wallPushUp = Exercise(
    id: 'wall_push_up',
    name: 'Wall Push-up',
    met: _metLight,
    cue:
        'Berdiri menghadap dinding, tangan selebar bahu di dinding. Tekuk '
        'siku hingga dada mendekati dinding, lalu dorong kembali.',
    harderId: 'incline_push_up',
    progressionGroup: 'push',
  );
  static const inclinePushUp = Exercise(
    id: 'incline_push_up',
    name: 'Incline Push-up',
    met: _metModerate,
    cue:
        'Tangan di tepi meja/kasur yang kokoh, badan lurus. Makin tinggi '
        'tumpuan, makin ringan.',
    easierId: 'wall_push_up',
    harderId: 'knee_push_up',
    progressionGroup: 'push',
  );
  static const kneePushUp = Exercise(
    id: 'knee_push_up',
    name: 'Push-up Lutut',
    met: _metModerate,
    cue:
        'Lutut di lantai, badan lurus dari lutut ke kepala, turunkan dada '
        'mendekati lantai.',
    easierId: 'incline_push_up',
    harderId: 'push_up',
    progressionGroup: 'push',
  );
  static const kneeWidePushUp = Exercise(
    id: 'knee_wide_push_up',
    name: 'Push-up Lutut Lebar',
    met: _metModerate,
    cue: 'Seperti push-up lutut, tangan dibuka lebih lebar dari bahu.',
    harderId: 'wide_push_up',
    progressionGroup: 'push_wide',
  );
  static const pushUp = Exercise(
    id: 'push_up',
    name: 'Push-up',
    met: _metModerate,
    cue:
        'Badan lurus dari kepala ke tumit, turunkan dada mendekati lantai. '
        'Terlalu berat? Tumpukan lutut di lantai.',
    easierId: 'knee_push_up',
    harderId: 'diamond_push_up',
    progressionGroup: 'push',
  );
  static const widePushUp = Exercise(
    id: 'wide_push_up',
    name: 'Push-up Lebar',
    met: _metModerate,
    cue: 'Tangan lebih lebar dari bahu, siku mengarah ke samping-belakang.',
    easierId: 'knee_wide_push_up',
    harderId: 'push_up_rotation',
    progressionGroup: 'push_wide',
  );
  static const diamondPushUp = Exercise(
    id: 'diamond_push_up',
    name: 'Diamond Push-up',
    met: _metModerate,
    cue:
        'Ibu jari dan telunjuk membentuk berlian di bawah dada. Lebih '
        'menekankan trisep. Boleh bertumpu lutut.',
    easierId: 'push_up',
    harderId: 'decline_push_up',
    progressionGroup: 'push',
  );
  static const declinePushUp = Exercise(
    id: 'decline_push_up',
    name: 'Decline Push-up',
    met: _metModerate,
    cue: 'Kaki di atas kursi, tangan di lantai. Badan tetap lurus.',
    easierId: 'diamond_push_up',
    harderId: 'plyo_push_up',
    progressionGroup: 'push',
  );
  static const plyoPushUp = Exercise(
    id: 'plyo_push_up',
    name: 'Push-up Eksplosif',
    met: _metVigorous,
    cue:
        'Dorong lantai sekuat mungkin hingga tangan sedikit terangkat, '
        'mendarat dengan siku sedikit ditekuk.',
    easierId: 'decline_push_up',
    progressionGroup: 'push',
  );
  static const pushUpRotation = Exercise(
    id: 'push_up_rotation',
    name: 'Push-up + Rotasi',
    met: _metModerate,
    cue:
        'Setelah push-up, putar badan ke samping dan angkat satu tangan ke '
        'atas. Bergantian kiri-kanan.',
    easierId: 'wide_push_up',
    progressionGroup: 'push_wide',
  );
  static const pikePushUp = Exercise(
    id: 'pike_push_up',
    name: 'Pike Push-up',
    met: _metModerate,
    cue:
        'Pinggul diangkat tinggi membentuk huruf V terbalik, tekuk siku '
        'hingga kepala mendekati lantai. Melatih bahu.',
    harderId: 'elevated_pike_push_up',
    progressionGroup: 'push_vertical',
  );
  static const elevatedPikePushUp = Exercise(
    id: 'elevated_pike_push_up',
    name: 'Pike Push-up Kaki di Kursi',
    met: _metModerate,
    cue:
        'Seperti pike push-up, tapi kaki di atas kursi agar beban bahu '
        'lebih besar.',
    easierId: 'pike_push_up',
    progressionGroup: 'push_vertical',
  );
  static const chairDip = Exercise(
    id: 'chair_dip',
    name: 'Tricep Dip (Kursi)',
    met: _metModerate,
    cue:
        'Tangan bertumpu di tepi kursi, turunkan badan dengan menekuk siku. '
        'Lutut ditekuk lebih ringan, kaki lurus lebih berat.',
  );

  // ---------- Tarik (punggung & bisep) ----------
  static const floorPull = Exercise(
    id: 'floor_pull',
    name: 'Floor Pull (Tarik Lantai)',
    met: _metLight,
    cue:
        'Tengkurap, lengan lurus ke depan. Tarik siku ke arah pinggang '
        'sambil sedikit mengangkat dada dan merapatkan tulang belikat.',
    harderId: 'towel_row',
    progressionGroup: 'pull',
  );
  static const towelRow = Exercise(
    id: 'towel_row',
    name: 'Towel Row (Handuk)',
    met: _metModerate,
    cue:
        'Kaitkan handuk kuat pada kusen atau gagang pintu yang kokoh, '
        'condongkan badan, lalu tarik dada mendekati tangan.',
    easierId: 'floor_pull',
    harderId: 'doorframe_row',
    progressionGroup: 'pull',
  );
  static const doorframeRow = Exercise(
    id: 'doorframe_row',
    name: 'Doorframe Row (Kusen Pintu)',
    met: _metModerate,
    cue:
        'Pegang tepi kusen pintu dengan kedua tangan, kaki maju sedikit, '
        'condongkan badan lalu tarik dada mendekati kusen.',
    easierId: 'towel_row',
    harderId: 'table_inverted_row',
    progressionGroup: 'pull',
  );
  static const tableInvertedRow = Exercise(
    id: 'table_inverted_row',
    name: 'Inverted Row (Tepi Meja)',
    met: _metModerate,
    cue:
        'Berbaring di bawah meja yang kokoh, pegang tepi meja, jaga badan '
        'lurus lalu tarik dada naik mendekati tepi meja.',
    easierId: 'doorframe_row',
    progressionGroup: 'pull',
  );
  static const superman = Exercise(
    id: 'superman',
    name: 'Superman',
    met: _metLight,
    cue: 'Tengkurap, angkat tangan, dada, dan kaki bersamaan, tahan 2 detik.',
    easierId: 'back_extension',
    harderId: 'prone_yt_raise',
    progressionGroup: 'pull_posture',
  );
  static const proneYTRaise = Exercise(
    id: 'prone_yt_raise',
    name: 'Angkat Lengan Y-T',
    met: _metLight,
    cue:
        'Tengkurap, angkat lengan membentuk huruf Y lalu T. Rapatkan tulang '
        'belikat. Melatih punggung atas.',
    easierId: 'superman',
    harderId: 'prone_ytw_raise',
    progressionGroup: 'pull_posture',
  );
  static const proneYTWRaise = Exercise(
    id: 'prone_ytw_raise',
    name: 'Angkat Lengan Y-T-W',
    met: _metLight,
    cue:
        'Tengkurap, angkat lengan membentuk huruf Y, lalu T, lalu tekuk '
        'siku membentuk W sambil merapatkan tulang belikat.',
    easierId: 'prone_yt_raise',
    progressionGroup: 'pull_posture',
  );

  // ---------- Perut & inti ----------
  static const crunch = Exercise(
    id: 'crunch',
    name: 'Crunch',
    met: _metLight,
    cue: 'Berbaring, lutut ditekuk, angkat bahu dari lantai dengan otot perut.',
    harderId: 'long_arm_crunch',
    progressionGroup: 'core_flexion',
  );
  static const longArmCrunch = Exercise(
    id: 'long_arm_crunch',
    name: 'Long-arm Crunch',
    met: _metLight,
    cue: 'Seperti crunch, tapi lengan lurus di atas kepala sejajar telinga.',
    easierId: 'crunch',
    harderId: 'reverse_crunch',
    progressionGroup: 'core_flexion',
  );
  static const reverseCrunch = Exercise(
    id: 'reverse_crunch',
    name: 'Reverse Crunch',
    met: _metLight,
    cue:
        'Lutut ditekuk 90°, kaki disilangkan. Tarik pinggul sedikit dari '
        'lantai dengan otot perut.',
    easierId: 'long_arm_crunch',
    harderId: 'vertical_leg_crunch',
    progressionGroup: 'core_flexion',
  );
  static const verticalLegCrunch = Exercise(
    id: 'vertical_leg_crunch',
    name: 'Vertical Leg Crunch',
    met: _metLight,
    cue:
        'Kaki lurus ke atas, disilangkan di pergelangan. Angkat badan ke '
        'arah lutut, dagu tidak menempel dada.',
    easierId: 'reverse_crunch',
    harderId: 'bicycle_crunch',
    progressionGroup: 'core_flexion',
  );
  static const bicycleCrunch = Exercise(
    id: 'bicycle_crunch',
    name: 'Bicycle Crunch',
    met: _metLight,
    cue:
        'Punggung bawah menempel lantai, lutut 45°. Sentuhkan siku ke lutut '
        'berlawanan seperti mengayuh, perlahan.',
    easierId: 'vertical_leg_crunch',
    progressionGroup: 'core_flexion',
  );
  static const deadBug = Exercise(
    id: 'dead_bug',
    name: 'Dead Bug',
    met: _metLight,
    cue:
        'Berbaring, tangan ke atas, lutut 90°. Turunkan tangan dan kaki '
        'berlawanan perlahan, punggung bawah tetap menempel lantai.',
    harderId: 'bird_dog',
    progressionGroup: 'core_stability',
  );
  static const birdDog = Exercise(
    id: 'bird_dog',
    name: 'Bird-Dog',
    met: _metLight,
    cue:
        'Posisi merangkak, luruskan satu tangan ke depan dan kaki '
        'berlawanan ke belakang bersamaan. Jaga punggung dan pinggul rata.',
    easierId: 'dead_bug',
    harderId: 'plank',
    progressionGroup: 'core_stability',
  );
  static const plank = Exercise(
    id: 'plank',
    name: 'Plank',
    met: _metLight,
    cue: 'Tahan badan lurus bertumpu pada siku, kencangkan perut.',
    easierId: 'bird_dog',
    harderId: 'hollow_hold',
    progressionGroup: 'core_stability',
  );
  static const hollowHold = Exercise(
    id: 'hollow_hold',
    name: 'Hollow Body Hold',
    met: _metLight,
    cue:
        'Berbaring telentang, tekan punggung bawah ke lantai, angkat bahu '
        'dan kaki lurus sedikit dari lantai lalu tahan.',
    easierId: 'plank',
    harderId: 'side_plank',
    progressionGroup: 'core_stability',
  );
  static const sidePlank = Exercise(
    id: 'side_plank',
    name: 'Side Plank',
    met: _metLight,
    cue:
        'Bertumpu pada satu siku, angkat pinggul hingga badan lurus dari '
        'kepala ke tumit. Kerjakan sisi kiri lalu kanan.',
    easierId: 'hollow_hold',
    harderId: 'plank_shoulder_tap',
    progressionGroup: 'core_stability',
  );
  static const plankShoulderTap = Exercise(
    id: 'plank_shoulder_tap',
    name: 'Plank Shoulder Tap',
    met: _metModerate,
    cue:
        'Posisi push-up, sentuh bahu berlawanan bergantian. Jaga pinggul '
        'tidak bergoyang.',
    easierId: 'side_plank',
    progressionGroup: 'core_stability',
  );

  // ---------- Kaki & bokong ----------
  static const boxSquat = Exercise(
    id: 'box_squat',
    name: 'Squat ke Kursi',
    met: _metModerate,
    cue:
        'Turunkan pinggul hingga bokong menyentuh kursi, lalu berdiri lagi '
        'tanpa duduk penuh.',
    harderId: 'squat',
    progressionGroup: 'squat',
  );
  static const squat = Exercise(
    id: 'squat',
    name: 'Squat',
    met: _metModerate,
    cue: 'Turunkan pinggul seperti mau duduk, lutut sejajar ujung kaki.',
    easierId: 'box_squat',
    harderId: 'squat_jump',
    progressionGroup: 'squat',
  );
  static const jumpSquat = Exercise(
    id: 'squat_jump',
    name: 'Squat Jump',
    met: _metVigorous,
    cue: 'Squat, lalu lompat setinggi mungkin, mendarat dengan lutut ditekuk.',
    easierId: 'squat',
    progressionGroup: 'squat',
  );
  static const reverseLunge = Exercise(
    id: 'reverse_lunge',
    name: 'Lunge Mundur',
    met: _metModerate,
    cue:
        'Langkah ke belakang, turunkan lutut belakang mendekati lantai. '
        'Lebih ramah lutut daripada lunge maju.',
    harderId: 'lunge',
    progressionGroup: 'single_leg',
  );
  static const lunge = Exercise(
    id: 'lunge',
    name: 'Lunge',
    met: _metModerate,
    cue: 'Langkah ke depan, turunkan lutut belakang. Bergantian kiri-kanan.',
    easierId: 'reverse_lunge',
    harderId: 'bulgarian_split_squat',
    progressionGroup: 'single_leg',
  );
  static const sideLunge = Exercise(
    id: 'side_lunge',
    name: 'Side Lunge',
    met: _metModerate,
    cue: 'Langkah lebar ke samping, tekuk satu lutut, kaki lain tetap lurus.',
  );
  static const bulgarianSplitSquat = Exercise(
    id: 'bulgarian_split_squat',
    name: 'Bulgarian Split Squat',
    met: _metModerate,
    cue:
        'Punggung kaki belakang di atas kursi, turunkan badan dengan kaki '
        'depan.',
    easierId: 'lunge',
    harderId: 'single_leg_squat_chair',
    progressionGroup: 'single_leg',
  );
  static const splitSquatJump = Exercise(
    id: 'split_squat_jump',
    name: 'Split Squat Jump',
    met: _metVigorous,
    cue: 'Posisi lunge, lompat dan tukar kaki di udara, mendarat pelan.',
  );
  static const singleLegSquatToChair = Exercise(
    id: 'single_leg_squat_chair',
    name: 'Squat 1 Kaki ke Kursi',
    met: _metModerate,
    cue:
        'Berdiri satu kaki di depan kursi, turun hingga menyentuh kursi, '
        'lalu berdiri dengan kaki yang sama.',
    easierId: 'bulgarian_split_squat',
    harderId: 'pistol_squat_prep',
    progressionGroup: 'single_leg',
  );
  static const pistolSquatPrep = Exercise(
    id: 'pistol_squat_prep',
    name: 'Pistol Squat (Bantuan Kusen)',
    met: _metModerate,
    cue:
        'Pegang kusen pintu untuk keseimbangan, angkat satu kaki lurus ke '
        'depan, turunkan badan penuh lalu berdiri lagi.',
    easierId: 'single_leg_squat_chair',
    progressionGroup: 'single_leg',
  );
  static const wallSit = Exercise(
    id: 'wall_sit',
    name: 'Wall Sit',
    met: _metModerate,
    cue: 'Bersandar di dinding dengan posisi duduk, paha sejajar lantai.',
  );
  static const calfRaise = Exercise(
    id: 'calf_raise',
    name: 'Calf Raise',
    met: _metLight,
    cue:
        'Berdiri, jinjitkan kaki setinggi mungkin, turunkan perlahan. Boleh '
        'berpegangan dinding.',
    harderId: 'single_leg_calf_raise',
    progressionGroup: 'calf',
  );
  static const singleLegCalfRaise = Exercise(
    id: 'single_leg_calf_raise',
    name: 'Calf Raise 1 Kaki',
    met: _metLight,
    cue: 'Seperti calf raise, tapi bertumpu pada satu kaki.',
    easierId: 'calf_raise',
    progressionGroup: 'calf',
  );
  static const stepUp = Exercise(
    id: 'step_up',
    name: 'Step-up ke Kursi',
    met: _metModerate,
    cue:
        'Naik ke kursi yang kokoh dengan satu kaki, dorong lewat tumit, '
        'lalu turun.',
  );
  static const gluteBridge = Exercise(
    id: 'glute_bridge',
    name: 'Glute Bridge',
    met: _metLight,
    cue:
        'Berbaring, tekuk lutut, angkat pinggul hingga lurus dengan paha. '
        'Remas bokong di atas.',
    harderId: 'single_leg_glute_bridge',
    progressionGroup: 'hinge',
  );
  static const singleLegGluteBridge = Exercise(
    id: 'single_leg_glute_bridge',
    name: 'Glute Bridge 1 Kaki',
    met: _metModerate,
    cue: 'Seperti glute bridge, satu kaki diangkat lurus.',
    easierId: 'glute_bridge',
    harderId: 'single_leg_rdl',
    progressionGroup: 'hinge',
  );
  static const singleLegRdl = Exercise(
    id: 'single_leg_rdl',
    name: 'Single-Leg Hip Hinge',
    met: _metModerate,
    cue:
        'Berdiri satu kaki, condongkan badan ke depan sambil meluruskan '
        'kaki belakang. Jaga punggung rata dan pinggul sejajar.',
    easierId: 'single_leg_glute_bridge',
    progressionGroup: 'hinge',
  );
  static const quadrupedHipExtension = Exercise(
    id: 'quadruped_hip_extension',
    name: 'Quadruped Hip Extension',
    met: _metLight,
    cue:
        'Posisi merangkak, angkat satu kaki ke belakang-atas dengan lutut '
        'ditekuk 90°. Punggung tetap rata.',
  );
  static const sideLyingLegRaise = Exercise(
    id: 'side_lying_leg_raise',
    name: 'Angkat Kaki Samping',
    met: _metLight,
    cue:
        'Berbaring miring, angkat kaki atas lurus ke atas lalu turunkan '
        'perlahan. Melatih bokong samping.',
  );

  // ---------- Mobilitas & pemulihan ----------
  static const childsPose = Exercise(
    id: 'childs_pose',
    name: "Child's Pose",
    met: _metLight,
    cue:
        'Duduk di atas tumit, rentangkan lengan lurus ke depan di lantai, '
        'rilekskan bahu dan tarik napas panjang.',
    harderId: 'cat_cow',
    progressionGroup: 'mobility_spine',
  );
  static const catCow = Exercise(
    id: 'cat_cow',
    name: 'Cat-Cow',
    met: _metLight,
    cue:
        'Posisi merangkak, lengkungkan punggung ke atas sambil buang napas, '
        'lalu turunkan perut dan angkat dada sambil tarik napas.',
    easierId: 'childs_pose',
    harderId: 'thoracic_rotation',
    progressionGroup: 'mobility_spine',
  );
  static const thoracicRotation = Exercise(
    id: 'thoracic_rotation',
    name: 'Rotasi Toraks',
    met: _metLight,
    cue:
        'Posisi merangkak, buka satu lengan ke atas sambil memutar dada '
        'dan mengikuti arah jari. Kerjakan kedua sisi.',
    easierId: 'cat_cow',
    progressionGroup: 'mobility_spine',
  );
  static const hipFlexorStretch = Exercise(
    id: 'hip_flexor_stretch',
    name: 'Peregangan Hip Flexor',
    met: _metLight,
    cue:
        'Berlutut satu kaki di depan, dorong pinggul perlahan ke depan '
        'hingga depan pangkal paha belakang terasa meregang.',
    harderId: 'worlds_greatest_stretch',
    progressionGroup: 'mobility_hip',
  );
  static const worldsGreatestStretch = Exercise(
    id: 'worlds_greatest_stretch',
    name: "World's Greatest Stretch",
    met: _metLight,
    cue:
        'Langkah lunge panjang, taruh satu tangan di lantai, putar dada '
        'dan angkat tangan lainnya ke atas sambil menatap jari.',
    easierId: 'hip_flexor_stretch',
    harderId: 'cossack_squat',
    progressionGroup: 'mobility_hip',
  );
  static const cossackSquat = Exercise(
    id: 'cossack_squat',
    name: 'Cossack Squat',
    met: _metModerate,
    cue:
        'Buka kaki lebar, turunkan pinggul ke satu sisi sedalam mungkin '
        'sementara kaki lain lurus dengan ujung jari menghadap atas.',
    easierId: 'worlds_greatest_stretch',
    progressionGroup: 'mobility_hip',
  );
  static const scapularWallSlide = Exercise(
    id: 'scapular_wall_slide',
    name: 'Scapular Wall Slide',
    met: _metLight,
    cue:
        'Sandarkan punggung dan belakang lengan ke dinding, geser lengan '
        'naik-turun perlahan tanpa mengangkat punggung bawah.',
  );
  static const hamstringStretch = Exercise(
    id: 'hamstring_stretch',
    name: 'Peregangan Hamstring',
    met: _metLight,
    cue:
        'Berdiri dengan satu tumit ke depan, dorong pinggul ke belakang '
        'sambil menjaga punggung lurus hingga paha belakang meregang.',
  );

  // ---------- Gerakan 5BX Chart 1 ----------
  static const toeTouchStretch = Exercise(
    id: 'toe_touch_stretch',
    name: 'Peregangan Sentuh Lantai',
    met: _metLight,
    cue:
        'Kaki dibuka, tangan ke atas. Bungkuk sentuh lantai, lalu tegak dan '
        'lengkungkan badan ke belakang. Lutut lurus, jangan dipaksa.',
  );
  static const partialSitUp = Exercise(
    id: 'partial_sit_up',
    name: 'Sit-up Setengah',
    met: _metModerate,
    cue:
        'Berbaring, kaki lurus, tangan di samping. Bangun sampai bisa melihat '
        'tumit.',
  );
  static const backExtension = Exercise(
    id: 'back_extension',
    name: 'Angkat Kepala & Kaki',
    met: _metLight,
    cue:
        'Tengkurap, telapak tangan di bawah paha. Angkat kepala dan satu kaki '
        'lurus, bergantian.',
    harderId: 'superman',
    progressionGroup: 'pull_posture',
  );
  static const stationaryRun = Exercise(
    id: 'stationary_run',
    name: 'Lari di Tempat',
    met: _metModerate,
    cue: 'Angkat kaki ±10 cm. Setiap 75 langkah, lakukan 10 lompatan gunting.',
    easierId: 'walk_in_place',
    harderId: 'butt_kicks',
    progressionGroup: 'cardio_stride',
  );
}

// ======================= Rujukan =======================

const _acsm2009 =
    'American College of Sports Medicine. Progression models in '
    'resistance training for healthy adults. Med Sci Sports Exerc. '
    '2009;41(3):687–708.';
const _acsm2026 =
    'American College of Sports Medicine. Position stand '
    'latihan kekuatan (pembaruan pedoman 2009). Med Sci Sports Exerc. '
    '2026;58(4):851–872.';

const _strengthBasis =
    'Pedoman ACSM 2026 dan WHO: latih semua kelompok otot '
    'besar minimal 2 hari per minggu. Latihan di rumah dengan berat badan '
    'juga efektif, dan manfaat terbesar datang dari mulai rutin berlatih. '
    'Takaran repetisi mengikuti model progresi ACSM (pemula 8–12 repetisi), '
    'lalu level naik dengan variasi gerakan yang lebih berat dan volume '
    'lebih banyak.';

String _scheduleFor(Level level) {
  final frequency = switch (level) {
    Level.pemula => '2–3× per minggu',
    Level.menengah => '3–4× per minggu',
    Level.lanjutan => '4–5× per minggu',
  };
  return '$frequency (frekuensi ACSM untuk level ${level.label.toLowerCase()}),'
      ' bergantian bagian tubuh. Beri jeda sekitar 48 jam sebelum melatih '
      'otot yang sama. Naik level jika semua putaran terasa ringan dan masih '
      'sanggup 1–2 repetisi lebih.';
}

WorkoutSource _strengthSource(
  Level level, {
  String origin = 'Pedoman ACSM 2009 & 2026',
  String? finding,
  String? citation,
}) {
  return WorkoutSource(
    origin: origin,
    citation: [
      if (citation != null) citation,
      _acsm2009,
      _acsm2026,
    ].join('\n\n'),
    summary: [if (finding != null) finding, _strengthBasis].join(' '),
    schedule: _scheduleFor(level),
  );
}

const _absFinding =
    'Pilihan gerakan dari studi EMG San Diego State University '
    '(Francis & Davis, untuk ACE): dari 13 gerakan perut, bicycle crunch '
    'paling mengaktifkan otot perut depan, disusul gerakan seperti reverse '
    'crunch, vertical leg crunch, dan long-arm crunch. Ditambah latihan '
    'stabilitas inti anti-ekstensi (dead bug, bird-dog, plank, hollow hold) '
    'yang ramah punggung bawah.';
const _absCitation =
    'Anders M. New study puts the crunch on ineffective ab '
    'exercises (studi oleh Francis P & Davis J, San Diego State University). '
    'ACE FitnessMatters. Mei/Juni 2001:9–11.';

const _glutesFinding =
    'Pilihan gerakan dari studi EMG ACE di University of '
    'Wisconsin–La Crosse (Porcari & Ristvedt): quadruped hip extension '
    'menghasilkan aktivasi bokong tertinggi, dan step-up, lunge, serta squat '
    'satu kaki terbukti efektif sebagai alternatif squat biasa.';
const _glutesCitation =
    'Studi ACE oleh Porcari JP & Ristvedt B, University '
    'of Wisconsin–La Crosse. American Council on Exercise, 2006.';

const _pullFinding =
    'Gerakan tarik berat badan seperti inverted row menghasilkan aktivasi '
    'punggung atas dan latissimus dorsi yang tinggi dengan beban tulang '
    'belakang bawah lebih rendah dibanding row bebas, menyeimbangkan latihan '
    'dorong di rumah tanpa alat khusus.';
const _pullCitation =
    'Fenwick CMJ, Brown SHM, McGill SM. Comparison of different rowing '
    'exercises: trunk muscle activation and lumbar spine motion, load, '
    'and stiffness. J Strength Cond Res. 2009;23(2):350–358.';

const _tabataSource = WorkoutSource(
  origin: 'Tabata et al., 1996',
  citation:
      'Tabata I, Nishimura K, Kouzaki M, et al. Effects of moderate-intensity '
      'endurance and high-intensity intermittent training on anaerobic '
      'capacity and VO2max. Med Sci Sports Exerc. 1996;28(10):1327–1330.',
  summary:
      'Protokol interval intensitas tinggi klasik: 20 detik kerja maksimal '
      'diselingi 10 detik istirahat selama 8 ronde (4 menit inti). Terbukti '
      'meningkatkan kapasitas aerobik dan anaerobik secara bersamaan dalam '
      'waktu singkat.',
  schedule:
      '1–2× per minggu sebagai pelengkap latihan kekuatan, dengan pemanasan '
      'dan pendinginan yang cukup.',
);

const _emomSource = WorkoutSource(
  origin: 'Gibala et al., 2012 & ACSM HIIT',
  citation:
      'Gibala MJ, Little JP, MacDonald MJ, Hawley JA. Physiological '
      'adaptations to low-volume, high-intensity interval training in health '
      'and disease. J Physiol. 2012;590(5):1077–1084.\n\n$_acsm2026',
  summary:
      'Format EMOM (Every Minute on the Minute): kerjakan target gerakan di '
      'awal setiap menit dan manfaatkan sisa menit untuk pemulihan sebelum '
      'menit berikutnya dimulai. Menjaga kualitas gerak sekaligus melatih '
      'daya tahan jantung-paru.',
  schedule:
      '1–2× per minggu untuk level lanjutan. Jaga tempo terkendali agar '
      'tersisa 15–20 detik pemulihan di tiap menit.',
);

const _hiitCardioSource = WorkoutSource(
  origin: 'Pedoman WHO & ACSM Kardio',
  citation:
      'Bull FC, Al-Ansari SS, Biddle S, et al. World Health Organization 2020 '
      'guidelines on physical activity and sedentary behaviour. Br J Sports '
      'Med. 2020;54(24):1451–1462.\n\n$_acsm2026',
  summary:
      'Sirkuit kardio berat badan dengan jeda terukur untuk melatih kebugaran '
      'jantung-paru secara aman di rumah tanpa peralatan khusus.',
  schedule:
      '2–3× per minggu, diselingi hari latihan kekuatan atau hari pemulihan.',
);

const _mobilitySource = WorkoutSource(
  origin: 'Pedoman Fleksibilitas ACSM',
  citation:
      'Garber CE, Blissmer B, Deschenes MR, et al. Quantity and quality of '
      'exercise for developing and maintaining cardiorespiratory, '
      'musculoskeletal, and neuromotor fitness in apparently healthy adults. '
      'Med Sci Sports Exerc. 2011;43(7):1334–1359.',
  summary:
      'Latihan mobilitas sendi dan peregangan aktif 10–15 menit untuk '
      'menjaga rentang gerak bahu, punggung atas, dan pinggul. Cocok '
      'dilakukan di hari istirahat atau setelah duduk lama.',
  schedule:
      'Boleh dilakukan setiap hari atau di hari istirahat. Bergerak pelan '
      'sebatas nyaman tanpa memaksa rasa nyeri.',
);

// ======================= Program =======================

const _warmUp = [WorkoutStep(Exercises.warmUpMarch, 60, kind: StepKind.warmUp)];
const _coolDown = [
  WorkoutStep(Exercises.coolDownStretch, 60, kind: StepKind.coolDown),
];

/// Istirahat di antara gerakan per level.
int _restFor(Level level) => level == Level.lanjutan ? 20 : 30;

WorkoutProgram _strength({
  required String id,
  required BodyFocus focus,
  required Level level,
  required String description,
  required int rounds,
  required List<WorkoutStep> steps,
  required WorkoutSource source,
  String? name,
}) {
  return WorkoutProgram(
    id: id,
    name: name ?? '${focus.label} ${level.label}',
    level: level,
    focus: focus,
    description: description,
    rounds: rounds,
    restSeconds: _restFor(level),
    warmUp: _warmUp,
    steps: steps,
    coolDown: _coolDown,
    source: source,
    progressive: true,
  );
}

const _hictSteps = [
  WorkoutStep(Exercises.jumpingJack, 30),
  WorkoutStep(Exercises.wallSit, 30),
  WorkoutStep(Exercises.pushUp, 30),
  WorkoutStep(Exercises.crunch, 30),
  WorkoutStep(Exercises.stepUp, 30),
  WorkoutStep(Exercises.squat, 30),
  WorkoutStep(Exercises.chairDip, 30),
  WorkoutStep(Exercises.plank, 30),
  WorkoutStep(Exercises.highKnees, 30),
  WorkoutStep(Exercises.lunge, 30),
  WorkoutStep(Exercises.pushUpRotation, 30),
  WorkoutStep(Exercises.sidePlank, 30, perSide: true),
];

const _hictSource = WorkoutSource(
  origin: "ACSM's Health & Fitness Journal, 2013",
  citation:
      'Klika B, Jordan C. High-intensity circuit training using body '
      'weight: maximum results with minimal investment. ACSM\'s Health & '
      'Fitness Journal. 2013;17(3):8–13.',
  summary:
      'Dirancang oleh Human Performance Institute berdasarkan tinjauan '
      'riset high-intensity circuit training. 12 gerakan untuk seluruh tubuh, '
      'masing-masing 30 detik dengan istirahat 10 detik, bergantian antara '
      'otot atas, bawah, dan inti supaya satu otot sempat pulih. Penulis '
      'menyarankan sirkuit diulang 2–3 kali.',
  schedule: 'Lakukan dengan intensitas tinggi (napas berat, sulit bicara).',
);

final workoutPrograms = <WorkoutProgram>[
  // ---------- Seluruh tubuh: protokol riset ----------
  const WorkoutProgram(
    id: 'rcaf_5bx_chart1',
    name: '5BX Level 1',
    level: Level.pemula,
    focus: BodyFocus.fullBody,
    description: 'Kebugaran dasar dari program Angkatan Udara Kanada',
    restSeconds: 0,
    steps: [
      WorkoutStep(Exercises.toeTouchStretch, 120),
      WorkoutStep(Exercises.partialSitUp, 60),
      WorkoutStep(Exercises.backExtension, 60),
      WorkoutStep(Exercises.kneePushUp, 60),
      WorkoutStep(Exercises.stationaryRun, 360),
    ],
    source: WorkoutSource(
      origin: 'Royal Canadian Air Force, 1961',
      citation:
          'Orban WAR. 5BX Plan for Physical Fitness. Royal Canadian Air '
          'Force, 1961.',
      summary:
          'Program 11 menit sehari untuk pilot di pangkalan terpencil, '
          'tanpa alat. Terdiri dari 6 tingkat (chart). Ini Chart 1, versi '
          'paling dasar. Pendekatannya menjadi model studi McMaster 2021.',
      schedule:
          'Setiap hari. Naik ke tingkat berikutnya jika semua gerakan '
          'sudah terasa ringan.',
    ),
  ),
  const WorkoutProgram(
    id: 'mcmaster_11min',
    name: 'Latihan 11 Menit McMaster',
    level: Level.pemula,
    focus: BodyFocus.fullBody,
    description: 'Interval kardio yang diuji pada orang dewasa kurang aktif',
    restSeconds: 0,
    warmUp: [WorkoutStep(Exercises.jumpingJack, 60, kind: StepKind.warmUp)],
    steps: [
      WorkoutStep(Exercises.modifiedBurpee, 60),
      WorkoutStep(Exercises.walkInPlace, 60, kind: StepKind.recovery),
      WorkoutStep(Exercises.highKnees, 60),
      WorkoutStep(Exercises.walkInPlace, 60, kind: StepKind.recovery),
      WorkoutStep(Exercises.splitSquatJump, 60),
      WorkoutStep(Exercises.walkInPlace, 60, kind: StepKind.recovery),
      WorkoutStep(Exercises.highKnees, 60),
      WorkoutStep(Exercises.walkInPlace, 60, kind: StepKind.recovery),
      WorkoutStep(Exercises.jumpSquat, 60),
    ],
    coolDown: [WorkoutStep(Exercises.walkInPlace, 60, kind: StepKind.coolDown)],
    source: WorkoutSource(
      origin: 'McMaster University, 2021',
      citation:
          'Archila LR, Bostad W, Joyner MJ, Gibala MJ. Simple bodyweight '
          'training improves cardiorespiratory fitness with minimal time '
          'commitment: a contemporary application of the 5BX approach. '
          'International Journal of Exercise Science. 2021;14(3):93–100.',
      summary:
          'Uji acak di McMaster University pada 20 orang dewasa yang '
          'kurang aktif. Setelah 6 minggu (3 sesi per minggu), kebugaran '
          'jantung-paru (VO₂peak) kelompok latihan lebih tinggi daripada '
          'kelompok kontrol. Kepatuhan peserta 100%.',
      schedule:
          '3× per minggu. Setiap gerakan 1 menit dengan tempo '
          '"menantang", diselingi 1 menit jalan di tempat.',
    ),
  ),
  const WorkoutProgram(
    id: 'hict_7min',
    name: '7-Minute Workout',
    level: Level.menengah,
    focus: BodyFocus.fullBody,
    description: 'Sirkuit intensitas tinggi seluruh tubuh',
    restSeconds: 10,
    steps: _hictSteps,
    source: _hictSource,
    // Penulis menyarankan 2–3 putaran, jadi boleh naik ke 2 putaran.
    progressive: true,
  ),
  const WorkoutProgram(
    id: 'hict_7min_x3',
    name: '7-Minute Workout × 3',
    level: Level.lanjutan,
    focus: BodyFocus.fullBody,
    description: 'Sirkuit intensitas tinggi, 3 putaran sesuai saran penulis',
    rounds: 3,
    restSeconds: 10,
    steps: _hictSteps,
    source: _hictSource,
  ),

  // ---------- Tubuh atas ----------
  _strength(
    id: 'upper_pemula',
    focus: BodyFocus.upper,
    level: Level.pemula,
    description: 'Dada, lengan, bahu, dan punggung tanpa alat',
    rounds: 2,
    steps: const [
      WorkoutStep.reps(Exercises.inclinePushUp, 10),
      WorkoutStep.reps(Exercises.chairDip, 8),
      WorkoutStep.reps(Exercises.superman, 10),
      WorkoutStep(Exercises.plank, 20),
    ],
    source: _strengthSource(Level.pemula),
  ),
  _strength(
    id: 'upper_menengah',
    focus: BodyFocus.upper,
    level: Level.menengah,
    description: 'Push-up, pike push-up untuk bahu, dan punggung atas',
    rounds: 3,
    steps: const [
      WorkoutStep.reps(Exercises.pushUp, 10),
      WorkoutStep.reps(Exercises.pikePushUp, 8),
      WorkoutStep.reps(Exercises.chairDip, 12),
      WorkoutStep.reps(Exercises.proneYTRaise, 10),
      WorkoutStep.reps(Exercises.plankShoulderTap, 10, perSide: true),
    ],
    source: _strengthSource(Level.menengah),
  ),
  _strength(
    id: 'upper_lanjutan',
    focus: BodyFocus.upper,
    level: Level.lanjutan,
    description: 'Variasi berat untuk dada, bahu, dan trisep',
    rounds: 3,
    steps: const [
      WorkoutStep.reps(Exercises.declinePushUp, 12),
      WorkoutStep.reps(Exercises.elevatedPikePushUp, 10),
      WorkoutStep.reps(Exercises.diamondPushUp, 12),
      WorkoutStep.reps(Exercises.superman, 15),
      WorkoutStep.reps(Exercises.plankShoulderTap, 15, perSide: true),
    ],
    source: _strengthSource(Level.lanjutan),
  ),

  // ---------- Tubuh bawah (bokong & kaki) ----------
  _strength(
    id: 'lower_pemula',
    focus: BodyFocus.lower,
    level: Level.pemula,
    description: 'Bokong dan kaki, gerakan pilihan studi ACE',
    rounds: 2,
    steps: const [
      WorkoutStep.reps(Exercises.gluteBridge, 12),
      WorkoutStep.reps(Exercises.quadrupedHipExtension, 10, perSide: true),
      WorkoutStep.reps(Exercises.boxSquat, 10),
      WorkoutStep.reps(Exercises.sideLyingLegRaise, 10, perSide: true),
    ],
    source: _strengthSource(
      Level.pemula,
      origin: 'ACE dan University of Wisconsin–La Crosse',
      finding: _glutesFinding,
      citation: _glutesCitation,
    ),
  ),
  _strength(
    id: 'lower_menengah',
    focus: BodyFocus.lower,
    level: Level.menengah,
    description: 'Step-up, lunge, hip hinge, dan glute bridge satu kaki',
    rounds: 3,
    steps: const [
      WorkoutStep.reps(Exercises.stepUp, 10, perSide: true),
      WorkoutStep.reps(Exercises.lunge, 10, perSide: true),
      WorkoutStep.reps(Exercises.singleLegGluteBridge, 10, perSide: true),
      WorkoutStep.reps(Exercises.singleLegRdl, 8, perSide: true),
      WorkoutStep.reps(Exercises.quadrupedHipExtension, 15, perSide: true),
      WorkoutStep.reps(Exercises.squat, 15),
    ],
    source: _strengthSource(
      Level.menengah,
      origin: 'ACE dan University of Wisconsin–La Crosse',
      finding: _glutesFinding,
      citation: _glutesCitation,
    ),
  ),
  _strength(
    id: 'lower_lanjutan',
    focus: BodyFocus.lower,
    level: Level.lanjutan,
    description: 'Squat satu kaki, Bulgarian split squat, dan plyometric',
    rounds: 3,
    steps: const [
      WorkoutStep.reps(Exercises.singleLegSquatToChair, 8, perSide: true),
      WorkoutStep.reps(Exercises.pistolSquatPrep, 6, perSide: true),
      WorkoutStep.reps(Exercises.bulgarianSplitSquat, 12, perSide: true),
      WorkoutStep.reps(Exercises.singleLegGluteBridge, 15, perSide: true),
      WorkoutStep.reps(Exercises.jumpSquat, 15),
      WorkoutStep.reps(Exercises.stepUp, 12, perSide: true),
    ],
    source: _strengthSource(
      Level.lanjutan,
      origin: 'ACE dan University of Wisconsin–La Crosse',
      finding: _glutesFinding,
      citation: _glutesCitation,
    ),
  ),
  _strength(
    id: 'legs_pemula',
    name: 'Kaki Pemula',
    focus: BodyFocus.lower,
    level: Level.pemula,
    description: 'Paha dan betis dengan bantuan kursi',
    rounds: 2,
    steps: const [
      WorkoutStep.reps(Exercises.boxSquat, 10),
      WorkoutStep.reps(Exercises.reverseLunge, 8, perSide: true),
      WorkoutStep(Exercises.wallSit, 20),
      WorkoutStep.reps(Exercises.calfRaise, 15),
    ],
    source: _strengthSource(Level.pemula),
  ),
  _strength(
    id: 'legs_menengah',
    name: 'Kaki Menengah',
    focus: BodyFocus.lower,
    level: Level.menengah,
    description: 'Squat, lunge tiga arah, dan wall sit lebih lama',
    rounds: 3,
    steps: const [
      WorkoutStep.reps(Exercises.squat, 15),
      WorkoutStep.reps(Exercises.lunge, 10, perSide: true),
      WorkoutStep.reps(Exercises.sideLunge, 8, perSide: true),
      WorkoutStep(Exercises.wallSit, 40),
      WorkoutStep.reps(Exercises.calfRaise, 20),
    ],
    source: _strengthSource(Level.menengah),
  ),
  _strength(
    id: 'legs_lanjutan',
    name: 'Kaki Lanjutan',
    focus: BodyFocus.lower,
    level: Level.lanjutan,
    description: 'Gerakan satu kaki dan plyometric',
    rounds: 3,
    steps: const [
      WorkoutStep.reps(Exercises.jumpSquat, 12),
      WorkoutStep.reps(Exercises.bulgarianSplitSquat, 10, perSide: true),
      WorkoutStep.reps(Exercises.splitSquatJump, 10),
      WorkoutStep.reps(Exercises.singleLegCalfRaise, 15, perSide: true),
      WorkoutStep(Exercises.wallSit, 60),
    ],
    source: _strengthSource(Level.lanjutan),
  ),

  // ---------- Dorong (dada, bahu, trisep) ----------
  _strength(
    id: 'push_pemula',
    focus: BodyFocus.push,
    level: Level.pemula,
    description: 'Push-up bertahap dari dinding hingga lutut untuk dasar dorong',
    rounds: 2,
    steps: const [
      WorkoutStep.reps(Exercises.wallPushUp, 12),
      WorkoutStep.reps(Exercises.inclinePushUp, 10),
      WorkoutStep.reps(Exercises.kneePushUp, 8),
      WorkoutStep.reps(Exercises.kneeWidePushUp, 8),
      WorkoutStep(Exercises.plank, 20),
    ],
    source: _strengthSource(Level.pemula),
  ),
  _strength(
    id: 'push_menengah',
    focus: BodyFocus.push,
    level: Level.menengah,
    description: 'Push-up penuh dengan variasi lebar dan diamond',
    rounds: 3,
    steps: const [
      WorkoutStep.reps(Exercises.pushUp, 10),
      WorkoutStep.reps(Exercises.widePushUp, 10),
      WorkoutStep.reps(Exercises.diamondPushUp, 8),
      WorkoutStep(Exercises.plank, 30),
    ],
    source: _strengthSource(Level.menengah),
  ),
  _strength(
    id: 'push_lanjutan',
    focus: BodyFocus.push,
    level: Level.lanjutan,
    description: 'Decline, diamond, dan push-up eksplosif',
    rounds: 3,
    steps: const [
      WorkoutStep.reps(Exercises.declinePushUp, 12),
      WorkoutStep.reps(Exercises.pushUp, 15),
      WorkoutStep.reps(Exercises.diamondPushUp, 12),
      WorkoutStep.reps(Exercises.plyoPushUp, 8),
      WorkoutStep(Exercises.plank, 45),
    ],
    source: _strengthSource(Level.lanjutan),
  ),

  // ---------- Tarik (punggung & bisep) ----------
  _strength(
    id: 'pull_pemula',
    focus: BodyFocus.pull,
    level: Level.pemula,
    description: 'Tarik ringan dengan handuk, lantai, dan aktivasi belikat',
    rounds: 2,
    steps: const [
      WorkoutStep.reps(Exercises.floorPull, 10),
      WorkoutStep.reps(Exercises.towelRow, 8),
      WorkoutStep.reps(Exercises.superman, 10),
      WorkoutStep.reps(Exercises.proneYTRaise, 8),
      WorkoutStep.reps(Exercises.scapularWallSlide, 10),
    ],
    source: _strengthSource(
      Level.pemula,
      origin: 'Fenwick et al. & ACSM',
      finding: _pullFinding,
      citation: _pullCitation,
    ),
  ),
  _strength(
    id: 'pull_menengah',
    focus: BodyFocus.pull,
    level: Level.menengah,
    description: 'Row kusen pintu, handuk, dan Y-T-W untuk punggung atas',
    rounds: 3,
    steps: const [
      WorkoutStep.reps(Exercises.doorframeRow, 10),
      WorkoutStep.reps(Exercises.towelRow, 12),
      WorkoutStep.reps(Exercises.proneYTWRaise, 10),
      WorkoutStep.reps(Exercises.floorPull, 12),
      WorkoutStep.reps(Exercises.superman, 12),
    ],
    source: _strengthSource(
      Level.menengah,
      origin: 'Fenwick et al. & ACSM',
      finding: _pullFinding,
      citation: _pullCitation,
    ),
  ),
  _strength(
    id: 'pull_lanjutan',
    focus: BodyFocus.pull,
    level: Level.lanjutan,
    description: 'Inverted row tepi meja dan volume tarik tinggi',
    rounds: 3,
    steps: const [
      WorkoutStep.reps(Exercises.tableInvertedRow, 10),
      WorkoutStep.reps(Exercises.doorframeRow, 15),
      WorkoutStep.reps(Exercises.proneYTWRaise, 12),
      WorkoutStep.reps(Exercises.floorPull, 15),
      WorkoutStep.reps(Exercises.superman, 15),
    ],
    source: _strengthSource(
      Level.lanjutan,
      origin: 'Fenwick et al. & ACSM',
      finding: _pullFinding,
      citation: _pullCitation,
    ),
  ),

  // ---------- Inti (perut, obliques, stabilitas) ----------
  _strength(
    id: 'core_pemula',
    focus: BodyFocus.core,
    level: Level.pemula,
    description: 'Gerakan inti dasar yang aman untuk punggung bawah',
    rounds: 2,
    steps: const [
      WorkoutStep.reps(Exercises.crunch, 12),
      WorkoutStep.reps(Exercises.deadBug, 8, perSide: true),
      WorkoutStep.reps(Exercises.birdDog, 8, perSide: true),
      WorkoutStep.reps(Exercises.reverseCrunch, 10),
      WorkoutStep(Exercises.plank, 20),
    ],
    source: _strengthSource(
      Level.pemula,
      origin: 'ACE dan San Diego State University, 2001',
      finding: _absFinding,
      citation: _absCitation,
    ),
  ),
  _strength(
    id: 'core_menengah',
    focus: BodyFocus.core,
    level: Level.menengah,
    description: 'Bicycle crunch, hollow hold, dan side plank dua sisi',
    rounds: 3,
    steps: const [
      WorkoutStep.reps(Exercises.bicycleCrunch, 12, perSide: true),
      WorkoutStep.reps(Exercises.reverseCrunch, 12),
      WorkoutStep.reps(Exercises.longArmCrunch, 12),
      WorkoutStep(Exercises.hollowHold, 25),
      WorkoutStep(Exercises.sidePlank, 40, perSide: true),
      WorkoutStep(Exercises.plank, 30),
    ],
    source: _strengthSource(
      Level.menengah,
      origin: 'ACE dan San Diego State University, 2001',
      finding: _absFinding,
      citation: _absCitation,
    ),
  ),
  _strength(
    id: 'core_lanjutan',
    focus: BodyFocus.core,
    level: Level.lanjutan,
    description: 'Volume tinggi dengan hollow hold, side plank, dan stabilitas',
    rounds: 3,
    steps: const [
      WorkoutStep.reps(Exercises.bicycleCrunch, 20, perSide: true),
      WorkoutStep.reps(Exercises.verticalLegCrunch, 15),
      WorkoutStep.reps(Exercises.reverseCrunch, 15),
      WorkoutStep(Exercises.hollowHold, 40),
      WorkoutStep(Exercises.sidePlank, 60, perSide: true),
      WorkoutStep(Exercises.mountainClimber, 30),
      WorkoutStep(Exercises.plank, 60),
    ],
    source: _strengthSource(
      Level.lanjutan,
      origin: 'ACE dan San Diego State University, 2001',
      finding: _absFinding,
      citation: _absCitation,
    ),
  ),

  // ---------- HIIT & Kardio ----------
  const WorkoutProgram(
    id: 'hiit_cardio_pemula',
    name: 'Sirkuit Kardio Pemula',
    level: Level.pemula,
    focus: BodyFocus.hiit,
    description: 'Sirkuit kardio tanpa alat dengan pemulihan aktif',
    rounds: 2,
    restSeconds: 20,
    warmUp: _warmUp,
    steps: [
      WorkoutStep(Exercises.jumpingJack, 30),
      WorkoutStep(Exercises.buttKicks, 30),
      WorkoutStep(Exercises.highKnees, 20),
      WorkoutStep(Exercises.mountainClimber, 20),
      WorkoutStep(Exercises.skaterJump, 25),
      WorkoutStep(Exercises.walkInPlace, 30, kind: StepKind.recovery),
    ],
    coolDown: _coolDown,
    source: _hiitCardioSource,
    progressive: true,
    format: WorkoutFormat.standard,
  ),
  const WorkoutProgram(
    id: 'hiit_tabata',
    name: 'Tabata 8 Ronde',
    level: Level.menengah,
    focus: BodyFocus.hiit,
    description: 'Protokol Tabata 20 detik kerja, 10 detik istirahat, 8 ronde',
    rounds: 2,
    restSeconds: 10,
    warmUp: _warmUp,
    steps: [
      WorkoutStep(Exercises.jumpSquat, 20),
      WorkoutStep(Exercises.mountainClimber, 20),
      WorkoutStep(Exercises.highKnees, 20),
      WorkoutStep(Exercises.skaterJump, 20),
    ],
    coolDown: _coolDown,
    source: _tabataSource,
    format: WorkoutFormat.tabata,
  ),
  const WorkoutProgram(
    id: 'hiit_emom_lanjutan',
    name: 'EMOM 12 Menit',
    level: Level.lanjutan,
    focus: BodyFocus.hiit,
    description: 'Kerjakan di awal tiap menit, istirahat di sisa waktu',
    rounds: 3,
    restSeconds: 0,
    warmUp: _warmUp,
    steps: [
      WorkoutStep(Exercises.burpee, 60),
      WorkoutStep(Exercises.jumpSquat, 60),
      WorkoutStep(Exercises.mountainClimber, 60),
      WorkoutStep(Exercises.skaterJump, 60),
    ],
    coolDown: _coolDown,
    source: _emomSource,
    format: WorkoutFormat.emom,
  ),

  // ---------- Mobilitas & Pemulihan ----------
  const WorkoutProgram(
    id: 'mobility_pemula',
    name: 'Mobilitas Harian 12 Menit',
    level: Level.pemula,
    focus: BodyFocus.mobility,
    description: 'Peregangan ringan untuk punggung, bahu, dan pinggul',
    rounds: 2,
    restSeconds: 10,
    steps: [
      WorkoutStep(Exercises.catCow, 45),
      WorkoutStep(Exercises.thoracicRotation, 60, perSide: true),
      WorkoutStep(Exercises.hipFlexorStretch, 60, perSide: true),
      WorkoutStep(Exercises.scapularWallSlide, 45),
      WorkoutStep(Exercises.hamstringStretch, 60, perSide: true),
      WorkoutStep(Exercises.childsPose, 45),
    ],
    source: _mobilitySource,
  ),
  const WorkoutProgram(
    id: 'mobility_menengah',
    name: 'Mobilitas Dinamis 14 Menit',
    level: Level.menengah,
    focus: BodyFocus.mobility,
    description: 'Mobilitas pinggul, toraks, dan cossack squat terkendali',
    rounds: 2,
    restSeconds: 10,
    steps: [
      WorkoutStep(Exercises.catCow, 45),
      WorkoutStep(Exercises.worldsGreatestStretch, 60, perSide: true),
      WorkoutStep(Exercises.thoracicRotation, 60, perSide: true),
      WorkoutStep(Exercises.cossackSquat, 60, perSide: true),
      WorkoutStep(Exercises.scapularWallSlide, 45),
      WorkoutStep(Exercises.hipFlexorStretch, 60, perSide: true),
      WorkoutStep(Exercises.childsPose, 45),
    ],
    source: _mobilitySource,
  ),
  const WorkoutProgram(
    id: 'mobility_lanjutan',
    name: 'Pemulihan & Mobilitas Penuh',
    level: Level.lanjutan,
    focus: BodyFocus.mobility,
    description: 'Alur mobilitas penuh untuk rentang gerak sendi dan pemulihan',
    rounds: 2,
    restSeconds: 10,
    steps: [
      WorkoutStep(Exercises.worldsGreatestStretch, 60, perSide: true),
      WorkoutStep(Exercises.cossackSquat, 60, perSide: true),
      WorkoutStep(Exercises.thoracicRotation, 60, perSide: true),
      WorkoutStep(Exercises.scapularWallSlide, 50),
      WorkoutStep(Exercises.hipFlexorStretch, 60, perSide: true),
      WorkoutStep(Exercises.hamstringStretch, 60, perSide: true),
      WorkoutStep(Exercises.childsPose, 50),
    ],
    source: _mobilitySource,
  ),
];

/// Pemetaan ID program lama (v1/v2) ke ID program v3, tetap mempertahankan
/// sufiks minggu program 4 minggu seperti `@m2`.
String migrateLegacyProgramId(String id) {
  final parts = id.split('@');
  final base = parts.first;
  final migratedBase = switch (base) {
    'chest_pemula' => 'push_pemula',
    'chest_menengah' => 'push_menengah',
    'chest_lanjutan' => 'push_lanjutan',
    'abs_pemula' => 'core_pemula',
    'abs_menengah' => 'core_menengah',
    'abs_lanjutan' => 'core_lanjutan',
    _ => base,
  };
  if (parts.length == 1) return migratedBase;
  return '$migratedBase@${parts.sublist(1).join('@')}';
}

/// Program pustaka dari id. Mendukung ID lama v1/v2 serta varian program
/// 4 minggu (`<id>@m2`) yang dikembalikan ke program dasarnya.
WorkoutProgram? programById(String id) {
  final baseId = migrateLegacyProgramId(id).split('@').first;
  for (final p in workoutPrograms) {
    if (p.id == baseId) return p;
  }
  return null;
}

// ======================= Katalog gerakan =======================

/// Semua gerakan inti per kategori, untuk menyusun latihan sendiri.
/// Pemanasan & pendinginan tidak termasuk (ditambahkan lewat opsi terpisah).
const exerciseCategories = <(String, List<Exercise>)>[
  (
    'Kardio & HIIT',
    [
      Exercises.jumpingJack,
      Exercises.highKnees,
      Exercises.buttKicks,
      Exercises.modifiedBurpee,
      Exercises.burpee,
      Exercises.mountainClimber,
      Exercises.skaterJump,
      Exercises.stationaryRun,
      Exercises.walkInPlace,
      Exercises.toeTouchStretch,
    ],
  ),
  (
    'Dorong (dada, bahu, trisep)',
    [
      Exercises.wallPushUp,
      Exercises.inclinePushUp,
      Exercises.kneePushUp,
      Exercises.kneeWidePushUp,
      Exercises.pushUp,
      Exercises.widePushUp,
      Exercises.diamondPushUp,
      Exercises.declinePushUp,
      Exercises.plyoPushUp,
      Exercises.pushUpRotation,
      Exercises.pikePushUp,
      Exercises.elevatedPikePushUp,
      Exercises.chairDip,
    ],
  ),
  (
    'Tarik (punggung & bisep)',
    [
      Exercises.floorPull,
      Exercises.towelRow,
      Exercises.doorframeRow,
      Exercises.tableInvertedRow,
      Exercises.superman,
      Exercises.proneYTRaise,
      Exercises.proneYTWRaise,
      Exercises.backExtension,
    ],
  ),
  (
    'Perut & inti',
    [
      Exercises.crunch,
      Exercises.longArmCrunch,
      Exercises.bicycleCrunch,
      Exercises.reverseCrunch,
      Exercises.verticalLegCrunch,
      Exercises.partialSitUp,
      Exercises.deadBug,
      Exercises.birdDog,
      Exercises.plank,
      Exercises.hollowHold,
      Exercises.sidePlank,
      Exercises.plankShoulderTap,
    ],
  ),
  (
    'Kaki & bokong',
    [
      Exercises.boxSquat,
      Exercises.squat,
      Exercises.jumpSquat,
      Exercises.reverseLunge,
      Exercises.lunge,
      Exercises.sideLunge,
      Exercises.bulgarianSplitSquat,
      Exercises.splitSquatJump,
      Exercises.singleLegSquatToChair,
      Exercises.pistolSquatPrep,
      Exercises.wallSit,
      Exercises.stepUp,
      Exercises.calfRaise,
      Exercises.singleLegCalfRaise,
      Exercises.gluteBridge,
      Exercises.singleLegGluteBridge,
      Exercises.singleLegRdl,
      Exercises.quadrupedHipExtension,
      Exercises.sideLyingLegRaise,
    ],
  ),
  (
    'Mobilitas & pemulihan',
    [
      Exercises.childsPose,
      Exercises.catCow,
      Exercises.thoracicRotation,
      Exercises.hipFlexorStretch,
      Exercises.worldsGreatestStretch,
      Exercises.cossackSquat,
      Exercises.scapularWallSlide,
      Exercises.hamstringStretch,
    ],
  ),
];

/// Daftar lengkap seluruh gerakan di pustaka (termasuk pemanasan & pendinginan).
final List<Exercise> allExercises = List.unmodifiable([
  for (final (_, list) in exerciseCategories) ...list,
  Exercises.warmUpMarch,
  Exercises.coolDownStretch,
]);

final Map<String, Exercise> _exerciseMap = {
  for (final e in allExercises) e.id: e,
};

/// Pencarian cepat gerakan berdasarkan [id].
Exercise? exerciseById(String id) => _exerciseMap[id];

/// Takaran awal saat gerakan ditambahkan ke latihan buatan: ikuti cara
/// gerakan itu dipakai di pustaka (repetisi atau waktu).
WorkoutStep defaultStepFor(Exercise exercise) {
  for (final program in workoutPrograms) {
    for (final step in program.steps) {
      if (step.exercise.id == exercise.id && step.isReps) {
        return WorkoutStep.reps(exercise, 10, perSide: step.perSide);
      }
    }
  }
  for (final program in workoutPrograms) {
    for (final step in program.steps) {
      if (step.exercise.id == exercise.id && step.perSide) {
        return WorkoutStep(exercise, 30, perSide: true);
      }
    }
  }
  return WorkoutStep(exercise, 30);
}

// ======================= Latihan buatan =======================

const _customSource = WorkoutSource(
  origin: 'Latihan buatanmu',
  citation: '$_acsm2009\n\n$_acsm2026',
  summary:
      'Panduan ACSM untuk menyusun latihan kekuatan: latih semua kelompok '
      'otot besar (dorong, tarik, bahu, inti, kaki) minimal 2 hari per '
      'minggu. Pemula cukup 8–12 repetisi per gerakan dengan 2–4 putaran. '
      'Selang-seling gerakan tubuh atas, bawah, dan inti supaya otot sempat '
      'pulih, dan beri jeda sekitar 48 jam sebelum melatih otot yang sama.',
  schedule:
      'Tambah repetisi atau putaran jika semua putaran terasa ringan dan '
      'masih sanggup 1–2 repetisi lebih.',
);

/// Ubah latihan buatan jadi program yang bisa diputar. Gerakan yang tidak
/// dikenal (mis. data lama) dilewati.
WorkoutProgram programFromCustom(CustomWorkout workout) {
  final steps = <WorkoutStep>[
    for (final item in workout.items)
      if (exerciseById(item.exerciseId) case final exercise?)
        item.isReps
            ? WorkoutStep.reps(exercise, item.amount, perSide: item.perSide)
            : WorkoutStep(exercise, item.amount, perSide: item.perSide),
  ];
  final count = steps.length;
  return WorkoutProgram(
    id: workout.programId,
    name: workout.name,
    level: Level.pemula,
    focus: BodyFocus.fullBody,
    description: '$count gerakan, ${workout.rounds} putaran, buatan sendiri',
    rounds: workout.rounds,
    restSeconds: workout.restSeconds,
    warmUp: workout.withWarmUp ? _warmUp : const [],
    steps: steps,
    coolDown: workout.withWarmUp ? _coolDown : const [],
    source: _customSource,
    isCustom: true,
  );
}
